import '../domain/duel.dart';
import '../domain/vote_state.dart';

abstract interface class DuelRepository {
  Future<List<Duel>> fetchDuels();

  Future<VoteReceipt> submitVote(String duelId, String candidateId);
}

class DuelRepositoryException implements Exception {
  const DuelRepositoryException(this.message);

  final String message;

  @override
  String toString() => message;
}
