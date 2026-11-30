import '../domain/challenge.dart';
import 'challenge_repository.dart';

class FakeChallengeRepository implements ChallengeRepository {
  FakeChallengeRepository({DateTime Function()? clock, this.flashEndsAt})
    : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  final DateTime? flashEndsAt;
  ChallengeCamp? _joinedCamp;

  @override
  Future<DailyChallenges> fetchDailyChallenges() async {
    final now = _clock();
    return DailyChallenges(
      flash: FlashChallenge(
        title: 'Ta meilleure danse sur Gbê',
        category: 'Défi flash',
        endsAt: flashEndsAt ?? now.add(const Duration(minutes: 7)),
      ),
      quests: const [
        DailyQuest(
          label: 'Voter',
          completed: 3,
          total: 3,
          icon: 'assets/images/icones/vote.webp',
        ),
        DailyQuest(
          label: 'Pronostiquer',
          completed: 1,
          total: 2,
          icon: 'assets/images/icones/flair.webp',
        ),
        DailyQuest(
          label: 'Partager',
          completed: 0,
          total: 1,
          icon: 'assets/images/icones/defi-flash.webp',
        ),
      ],
      streakDays: 12,
      streakHistory: const [true, true, true, true, true, false, true],
      freezeCount: 2,
      sundayTheme: 'Ton plus beau coucher de soleil',
    );
  }

  @override
  Future<ChallengeCamp?> fetchJoinedCamp() async => _joinedCamp;

  @override
  Future<void> joinCamp(ChallengeCamp camp) async {
    _joinedCamp = camp;
  }
}
