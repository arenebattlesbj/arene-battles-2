import '../domain/challenge.dart';

abstract interface class ChallengeRepository {
  Future<DailyChallenges> fetchDailyChallenges();

  Future<ChallengeCamp?> fetchJoinedCamp();

  Future<void> joinCamp(ChallengeCamp camp);
}
