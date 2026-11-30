import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/arene_api_client.dart';

class RemoteTournamentSummary {
  const RemoteTournamentSummary({
    required this.id,
    required this.title,
    required this.category,
    required this.prizePoolFcfa,
    required this.slotsCount,
    required this.status,
  });

  final String id;
  final String title;
  final String category;
  final int prizePoolFcfa;
  final int slotsCount;
  final String status;
}

class ApiSeasonRepository {
  ApiSeasonRepository(this._client);

  final AreneApiClient _client;

  Future<RemoteTournamentSummary?> fetchActiveTournament() async {
    if (!AreneApiConfig.isConfigured) return null;
    try {
      final res = await _client.dio.get<List<dynamic>>('/tournaments');
      final list = res.data ?? const [];
      if (list.isEmpty || list.first is! Map<String, dynamic>) return null;
      final first = list.first as Map<String, dynamic>;
      final id = first['id'] as String?;
      if (id == null) return null;

      final detail = await _client.dio.get<Map<String, dynamic>>(
        '/tournaments/$id',
      );
      final body = detail.data ?? const {};
      return RemoteTournamentSummary(
        id: id,
        title: (first['title'] as String?) ?? 'Tournoi Arène',
        category: (first['category'] as String?) ?? 'Danse',
        prizePoolFcfa:
            (body['prizePoolFcfa'] as num?)?.toInt() ??
            (first['guaranteedPrizeFcfa'] as num?)?.toInt() ??
            150000,
        slotsCount: (first['slotsCount'] as num?)?.toInt() ?? 8,
        status: (first['status'] as String?) ?? 'LIVE',
      );
    } on Exception {
      return null;
    }
  }
}

final activeRemoteTournamentProvider = FutureProvider<RemoteTournamentSummary?>((
  ref,
) {
  final client = ref.watch(areneApiClientProvider);
  return ApiSeasonRepository(client).fetchActiveTournament();
});
