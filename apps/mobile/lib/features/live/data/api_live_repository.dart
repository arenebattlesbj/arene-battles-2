import 'dart:async';

import 'package:socket_io_client/socket_io_client.dart' as io;

import '../../../core/network/arene_api_client.dart';
import '../../duels/duels.dart' show DuelCamp;
import '../domain/live_battle.dart';
import 'fake_live_repository.dart';
import 'live_repository.dart';

class ApiLiveRepository implements LiveRepository {
  ApiLiveRepository(this._client);

  final AreneApiClient _client;
  final Map<String, StreamController<LiveEvent>> _controllers = {};
  final Map<String, io.Socket> _sockets = {};
  var _disposed = false;

  @override
  Stream<LiveEvent> watchEvents(String battleId) {
    final controller = _controllers.putIfAbsent(
      battleId,
      () => StreamController<LiveEvent>.broadcast(),
    );

    if (!_sockets.containsKey(battleId)) {
      _connectSocket(battleId, controller);
      unawaited(_syncInitialEvents(battleId, controller));
    }
    return controller.stream;
  }

  Future<void> _syncInitialEvents(
    String battleId,
    StreamController<LiveEvent> controller,
  ) async {
    try {
      final response = await _client.dio.get<List<dynamic>>(
        '/battles/$battleId/events',
        queryParameters: {'after': 0},
      );
      for (final raw in response.data ?? const []) {
        if (raw is Map<String, dynamic>) {
          final parsed = _mapEvent(raw);
          if (parsed != null && !controller.isClosed) controller.add(parsed);
        }
      }
    } on Exception {
      // Fallback silencieux sur le premier événement d'accueil si la bataille locale est en attente.
      if (!controller.isClosed) {
        controller.add(
          const LivePassageStarted(
            round: 1,
            activeCamp: DuelCamp.a,
            remainingSeconds: 120,
            spectatorCount: 1,
            scoreA: 0,
            scoreB: 0,
          ),
        );
      }
    }
  }

  void _connectSocket(
    String battleId,
    StreamController<LiveEvent> controller,
  ) {
    final token = _client.accessToken;
    final builder = io.OptionBuilder()
        .setTransports(['websocket'])
        .disableAutoConnect();
    if (token != null && token.isNotEmpty) {
      builder.setAuth({'token': token});
    }
    final socket = io.io(_client.baseUrl, builder.build());
    socket.onConnect((_) {
      socket.emit('battle:join', {'battleId': battleId, 'lastSeq': 0});
    });
    socket.on('event', (payload) {
      if (payload is Map<String, dynamic>) {
        final mapped = _mapEvent(payload);
        if (mapped != null && !controller.isClosed) controller.add(mapped);
      }
    });
    socket.connect();
    _sockets[battleId] = socket;
  }

  @override
  Future<bool> sendDrum(String battleId, DuelCamp camp) async {
    _sockets[battleId]?.emit('battle:drum', {
      'battleId': battleId,
      'side': camp == DuelCamp.a ? 'A' : 'B',
    });
    return true;
  }

  @override
  Future<void> sendGift(String battleId, LiveGift gift, DuelCamp camp) async {
    await _client.dio.post<Map<String, dynamic>>(
      '/payments/gifts',
      data: {
        'idempotencyKey':
            'live-$battleId-${gift.id}-${DateTime.now().microsecondsSinceEpoch}',
        'battleId': battleId,
        'side': camp == DuelCamp.a ? 'A' : 'B',
        'recipientUserId': camp == DuelCamp.a ? 'zenith' : 'nova',
        'donorName': 'Spectateur',
        'itemCode': _toBackendGiftCode(gift.id),
      },
    );
  }

  @override
  Future<void> sendReaction(String battleId, LiveReaction reaction) async {
    _sockets[battleId]?.emit('battle:reaction', {
      'battleId': battleId,
      'reaction': reaction.name,
    });
  }

  @override
  Future<void> castVote(String battleId, DuelCamp camp) async {
    _sockets[battleId]?.emit('battle:vote', {
      'battleId': battleId,
      'side': camp == DuelCamp.a ? 'A' : 'B',
    });
  }

  @override
  void openVote(String battleId) {}

  @override
  void closeVote(String battleId) {}

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    for (final socket in _sockets.values) {
      socket.dispose();
    }
    _sockets.clear();
    for (final controller in _controllers.values) {
      unawaited(controller.close());
    }
    _controllers.clear();
  }
}

String _toBackendGiftCode(String mobileGiftId) => switch (mobileGiftId) {
  'tambour' => 'tambour_nuit',
  'flamme' || 'projecteur' => 'couronne_flamme',
  'grande-arene' => 'lion_royal',
  _ => 'etincelle',
};

LiveEvent? _mapEvent(Map<String, dynamic> raw) {
  final type = raw['type'] as String?;
  switch (type) {
    case 'ENERGY_TICK':
      final energyA = (raw['energyA'] as num?)?.toInt() ?? 0;
      return LiveEnergyTick(
        camp: DuelCamp.a,
        percentage: (energyA / 100).round().clamp(0, 100),
      );
    case 'PERFORMANCE_STARTED':
      return LivePassageStarted(
        round: (raw['round'] as num?)?.toInt() ?? 1,
        activeCamp: raw['side'] == 'B' ? DuelCamp.b : DuelCamp.a,
        remainingSeconds: 120,
        spectatorCount: 1,
        scoreA: 0,
        scoreB: 0,
      );
    case 'VOTE_OPENED':
      return const LiveVoteOpened(secondsLeft: 60, voterCount: 0);
    case 'VOTE_CLOSED':
      return const LiveVoteClosed();
    case 'GIFT_CONFIRMED':
      final itemCode = raw['itemCode'] as String? ?? 'tambour_nuit';
      final gift = FakeLiveRepository.gifts.firstWhere(
        (g) => _toBackendGiftCode(g.id) == itemCode || g.id == itemCode,
        orElse: () => FakeLiveRepository.gifts.first,
      );
      return LiveGiftConfirmed(
        gift: gift,
        camp: raw['side'] == 'B' ? DuelCamp.b : DuelCamp.a,
        confirmation: DateTime.now().microsecondsSinceEpoch,
      );
    default:
      return null;
  }
}
