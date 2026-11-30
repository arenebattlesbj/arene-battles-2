import '../../../core/network/arene_api_client.dart';
import '../domain/duel.dart';
import '../domain/vote_state.dart';
import 'duel_repository.dart';
import 'fake_duel_repository.dart';

class ApiDuelRepository implements DuelRepository {
  ApiDuelRepository(this._client);

  final AreneApiClient _client;
  final Map<String, String> _matchToTournament = {};

  @override
  Future<List<Duel>> fetchDuels() async {
    try {
      final listResponse = await _client.dio.get<List<dynamic>>('/tournaments');
      final tournaments = listResponse.data ?? const [];
      final duels = <Duel>[];

      for (final raw in tournaments) {
        if (raw is! Map<String, dynamic>) continue;
        final tournamentId = raw['id'] as String?;
        final category = (raw['category'] as String?) ?? 'Tournoi';
        final title = (raw['title'] as String?) ?? 'Duel Arène';
        if (tournamentId == null) continue;

        final detailResponse = await _client.dio.get<Map<String, dynamic>>(
          '/tournaments/$tournamentId',
        );
        final detail = detailResponse.data ?? const {};
        final matches = (detail['matches'] as List<dynamic>?) ?? const [];

        for (final rawMatch in matches) {
          if (rawMatch is! Map<String, dynamic>) continue;
          if (rawMatch['status'] != 'OPEN') continue;
          final matchId = rawMatch['id'] as String?;
          final nameA = rawMatch['creatorA'] as String?;
          final nameB = rawMatch['creatorB'] as String?;
          if (matchId == null || nameA == null || nameB == null) continue;

          _matchToTournament[matchId] = tournamentId;
          final votesA = (rawMatch['votesA'] as num?)?.toInt() ?? 0;
          final votesB = (rawMatch['votesB'] as num?)?.toInt() ?? 0;

          duels.add(
            Duel(
              id: matchId,
              question: '$title · Choisis ton favori',
              category: category,
              campA: DuelCandidate(
                id: 'A',
                name: nameA,
                camp: DuelCamp.a,
                initial: nameA.isNotEmpty ? nameA[0].toUpperCase() : 'A',
              ),
              campB: DuelCandidate(
                id: 'B',
                name: nameB,
                camp: DuelCamp.b,
                initial: nameB.isNotEmpty ? nameB[0].toUpperCase() : 'B',
              ),
              voterCount: votesA + votesB,
              verdictTime: rawMatch['mode'] == 'LIVE' ? 'En direct' : '21 h',
            ),
          );
        }
      }

      if (duels.isEmpty) {
        return FakeDuelRepository.sampleDuels;
      }
      return List.unmodifiable(duels);
    } on Exception {
      return FakeDuelRepository.sampleDuels;
    }
  }

  @override
  Future<VoteReceipt> submitVote(String duelId, String candidateId) async {
    final tournamentId = _matchToTournament[duelId];
    if (tournamentId == null) {
      throw const DuelRepositoryException(
        'Ce duel nécessite une synchronisation serveur.',
      );
    }
    try {
      final side = candidateId == 'B' ? 'B' : 'A';
      final response = await _client.dio.post<Map<String, dynamic>>(
        '/tournaments/$tournamentId/matches/$duelId/vote',
        data: {'side': side},
      );
      final data = response.data ?? const {};
      if (data['accepted'] != true) {
        final reason = data['reason'] as String? ?? '';
        throw DuelRepositoryException(_mapVoteRefusal(reason));
      }

      final votesA = (data['votesA'] as num?)?.toInt() ?? 1;
      final votesB = (data['votesB'] as num?)?.toInt() ?? 0;
      final total = votesA + votesB;
      final pctA = total == 0 ? 50 : ((votesA * 100) / total).round();
      final pctB = 100 - pctA;
      final now = DateTime.now();

      return VoteReceipt(
        time:
            '${now.hour.toString().padLeft(2, '0')} h ${now.minute.toString().padLeft(2, '0')}',
        number: total,
        campAPercentage: pctA,
        campBPercentage: pctB,
      );
    } on DuelRepositoryException {
      rethrow;
    } on Exception catch (error) {
      throw DuelRepositoryException(
        AreneApiClient.extractErrorMessage(
          error,
          fallback: 'Ton vote n’a pas pu être enregistré.',
        ),
      );
    }
  }
}

String _mapVoteRefusal(String reason) => switch (reason) {
  'NOT_VERIFIED' => 'Vérifie ton compte avant de voter.',
  'MATCH_NOT_OPEN' => 'Ce duel n’est plus ouvert aux votes.',
  'PARTICIPANT' => 'Les candidats ne peuvent pas voter pour leur duel.',
  'ALREADY_VOTED' => 'Tu as déjà voté pour ce duel.',
  'DEVICE_ALREADY_VOTED' => 'Un vote a déjà été enregistré depuis ce téléphone.',
  _ => 'Vote refusé par le serveur.',
};
