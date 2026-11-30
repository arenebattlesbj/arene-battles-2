import 'dart:async';

import '../../duels/duels.dart' show DuelCamp;
import '../../../core/design/arene_images.dart';
import '../domain/live_battle.dart';
import 'live_repository.dart';

class FakeLiveRepository implements LiveRepository {
  FakeLiveRepository({LiveEvent? openingEvent})
    : _openingEvent =
          openingEvent ??
          const LivePassageStarted(
            round: 2,
            activeCamp: DuelCamp.a,
            remainingSeconds: 120,
            spectatorCount: 3214,
            scoreA: 2,
            scoreB: 1,
          );

  static final gifts = List<LiveGift>.unmodifiable([
    LiveGift(
      id: 'sponsor-applaudissements',
      name: 'Applaudissements',
      image: AreneImages.cadeaux.applaudissements,
      priceFcfa: 0,
      energyGain: 5,
      isSponsorGift: true,
    ),
    LiveGift(
      id: 'tambour',
      name: 'Tambour',
      image: AreneImages.cadeaux.tambour,
      priceFcfa: 100,
      energyGain: 5,
    ),
    LiveGift(
      id: 'flamme',
      name: 'Flamme du camp',
      image: AreneImages.cadeaux.flammeDuCamp,
      priceFcfa: 500,
      energyGain: 10,
    ),
    LiveGift(
      id: 'projecteur',
      name: 'Projecteur',
      image: AreneImages.cadeaux.projecteur,
      priceFcfa: 1500,
      energyGain: 20,
    ),
    LiveGift(
      id: 'grande-arene',
      name: 'Grande Arène',
      image: AreneImages.cadeaux.grandeArene,
      priceFcfa: 5000,
      energyGain: 40,
      lightsUpArena: true,
    ),
  ]);

  final LiveEvent _openingEvent;
  final Map<String, StreamController<LiveEvent>> _controllers = {};
  final Map<String, int> _energyA = {};
  final Map<String, int> _energyB = {};
  final Map<String, List<DateTime>> _drumHits = {};
  final Map<String, Set<int>> _votedRounds = {};
  final Map<String, int> _openRounds = {};
  final Map<String, int> _voterCounts = {};
  final Map<String, int> _giftConfirmation = {};
  final Map<String, int> _reactionConfirmation = {};
  final Map<String, Timer> _tickTimers = {};
  final Map<String, Timer> _countdownTimers = {};
  final Map<String, Timer> _passageTimers = {};
  final Map<String, int> _passageRemaining = {};
  final Map<String, DuelCamp> _activePassageCamp = {};
  final Map<String, int> _rounds = {};
  var _disposed = false;

  @override
  Stream<LiveEvent> watchEvents(String battleId) async* {
    final controller = _controllerFor(battleId);
    yield _openingEvent;
    var tick = 0;
    _tickTimers[battleId]?.cancel();
    _tickTimers[battleId] = Timer.periodic(const Duration(milliseconds: 250), (
      _,
    ) {
      tick++;
      final camp = tick.isEven ? DuelCamp.a : DuelCamp.b;
      controller.add(
        LiveEnergyTick(
          camp: camp,
          percentage: camp == DuelCamp.a
              ? _energyA[battleId] ?? 0
              : _energyB[battleId] ?? 0,
        ),
      );
    });
    if (_openingEvent is LiveVoteOpened) {
      _openRounds[battleId] = _rounds[battleId] ?? 2;
      _voterCounts[battleId] = _openingEvent.voterCount;
      _startCountdown(battleId, _openingEvent.secondsLeft);
    } else if (_openingEvent is LivePassageStarted) {
      _rounds[battleId] = _openingEvent.round;
      _activePassageCamp[battleId] = _openingEvent.activeCamp;
      _passageRemaining[battleId] = _openingEvent.remainingSeconds;
      _startPassageCountdown(battleId);
    }
    try {
      yield* controller.stream;
    } finally {
      _tickTimers.remove(battleId)?.cancel();
      _countdownTimers.remove(battleId)?.cancel();
    }
  }

  @override
  Future<bool> sendDrum(String battleId, DuelCamp camp) async {
    final now = DateTime.now();
    final hits = _drumHits.putIfAbsent(battleId, () => []);
    hits.removeWhere(
      (hit) => now.difference(hit) >= const Duration(seconds: 1),
    );
    if (hits.length >= 10) return false;
    hits.add(now);
    final previous = _energyFor(battleId, camp);
    final next = (previous + 1).clamp(0, 100);
    _setEnergy(battleId, camp, next);
    _controllerFor(battleId).add(LiveEnergyTick(camp: camp, percentage: next));
    return true;
  }

  @override
  Future<void> sendGift(String battleId, LiveGift gift, DuelCamp camp) async {
    final controller = _controllerFor(battleId);
    final confirmation = (_giftConfirmation[battleId] ?? 0) + 1;
    _giftConfirmation[battleId] = confirmation;
    controller.add(
      LiveGiftConfirmed(gift: gift, camp: camp, confirmation: confirmation),
    );
    final next = (_energyFor(battleId, camp) + gift.energyGain).clamp(0, 100);
    _setEnergy(battleId, camp, next);
    controller.add(LiveEnergyTick(camp: camp, percentage: next));
  }

  @override
  Future<void> castVote(String battleId, DuelCamp camp) async {
    final round = _openRounds[battleId];
    if (round == null) {
      throw StateError('Le vote est fermé.');
    }
    final votedRounds = _votedRounds.putIfAbsent(battleId, () => <int>{});
    if (votedRounds.contains(round)) {
      throw StateError('Un seul vote est autorisé par manche.');
    }
    votedRounds.add(round);
    final voterCount = (_voterCounts[battleId] ?? 48_213) + 1;
    _voterCounts[battleId] = voterCount;
    _controllerFor(battleId)
        .add(LiveVoteRegistered(camp: camp, voterCount: voterCount));
  }

  @override
  Future<void> sendReaction(String battleId, LiveReaction reaction) async {
    final confirmation = (_reactionConfirmation[battleId] ?? 0) + 1;
    _reactionConfirmation[battleId] = confirmation;
    _controllerFor(battleId)
        .add(LiveReactionSent(reaction: reaction, confirmation: confirmation));
  }

  @override
  void openVote(String battleId) {
    final round = _openRounds[battleId] ?? 2;
    _openRounds[battleId] = round;
    _voterCounts.putIfAbsent(battleId, () => 48_213);
    _controllerFor(
      battleId,
    ).add(LiveVoteOpened(voterCount: _voterCounts[battleId]!, secondsLeft: 60));
    _startCountdown(battleId, 60);
  }

  @override
  void closeVote(String battleId) {
    _openRounds.remove(battleId);
    _countdownTimers.remove(battleId)?.cancel();
    _controllerFor(battleId).add(const LiveVoteClosed());
  }

  int _energyFor(String battleId, DuelCamp camp) =>
      camp == DuelCamp.a ? _energyA[battleId] ?? 0 : _energyB[battleId] ?? 0;

  void _setEnergy(String battleId, DuelCamp camp, int value) {
    if (camp == DuelCamp.a) {
      _energyA[battleId] = value;
    } else {
      _energyB[battleId] = value;
    }
  }

  StreamController<LiveEvent> _controllerFor(String battleId) => _controllers
      .putIfAbsent(battleId, () => StreamController<LiveEvent>.broadcast());

  void _startCountdown(String battleId, int seconds) {
    _countdownTimers[battleId]?.cancel();
    var remaining = seconds;
    _countdownTimers[battleId] = Timer.periodic(const Duration(seconds: 1), (
      timer,
    ) {
      remaining--;
      if (remaining <= 0) {
        timer.cancel();
        closeVote(battleId);
        return;
      }
      _controllerFor(battleId).add(LiveVoteCountdownTick(remaining));
    });
  }

  void _startPassageCountdown(String battleId) {
    _passageTimers[battleId]?.cancel();
    _passageTimers[battleId] = Timer.periodic(const Duration(seconds: 1), (
      timer,
    ) {
      final remaining = (_passageRemaining[battleId] ?? 0) - 1;
      if (remaining > 0) {
        _passageRemaining[battleId] = remaining;
        _controllerFor(battleId).add(LivePassageCountdownTick(remaining));
        return;
      }

      timer.cancel();
      _passageTimers.remove(battleId);
      final camp = _activePassageCamp[battleId] ?? DuelCamp.a;
      if (camp == DuelCamp.a) {
        _activePassageCamp[battleId] = DuelCamp.b;
        _passageRemaining[battleId] = 120;
        _controllerFor(battleId).add(
          LivePassageStarted(
            round: _rounds[battleId] ?? 2,
            activeCamp: DuelCamp.b,
            remainingSeconds: 120,
            spectatorCount: 3214,
            scoreA: 2,
            scoreB: 1,
          ),
        );
        _startPassageCountdown(battleId);
      } else {
        openVote(battleId);
      }
    });
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    for (final timer in _tickTimers.values) {
      timer.cancel();
    }
    for (final timer in _countdownTimers.values) {
      timer.cancel();
    }
    for (final timer in _passageTimers.values) {
      timer.cancel();
    }
    for (final controller in _controllers.values) {
      unawaited(controller.close());
    }
  }
}
