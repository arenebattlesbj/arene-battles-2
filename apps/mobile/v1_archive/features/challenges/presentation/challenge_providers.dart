import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/challenge_repository.dart';
import '../data/fake_challenge_repository.dart';
import '../domain/challenge.dart';

final challengeRepositoryProvider = Provider<ChallengeRepository>(
  (ref) => FakeChallengeRepository(),
);

final dailyChallengesProvider = FutureProvider<DailyChallenges>(
  (ref) => ref.watch(challengeRepositoryProvider).fetchDailyChallenges(),
);

final joinedChallengeCampProvider = FutureProvider<ChallengeCamp?>(
  (ref) => ref.watch(challengeRepositoryProvider).fetchJoinedCamp(),
);
