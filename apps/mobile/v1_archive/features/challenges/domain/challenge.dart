enum ChallengeCamp { afrobeats, zinli }

class FlashChallenge {
  const FlashChallenge({
    required this.title,
    required this.category,
    required this.endsAt,
  });

  final String title;
  final String category;
  final DateTime endsAt;

  Duration remainingAt(DateTime now) {
    final remaining = endsAt.difference(now);
    return remaining.isNegative ? Duration.zero : remaining;
  }

  String remainingLabel(DateTime now) {
    final remaining = remainingAt(now);
    if (remaining == Duration.zero) return 'Défi terminé · vote en cours';
    final minutes = remaining.inSeconds == 0
        ? 1
        : (remaining.inSeconds + 59) ~/ 60;
    return '$category · $minutes min';
  }
}

class DailyQuest {
  const DailyQuest({
    required this.label,
    required this.completed,
    required this.total,
    required this.icon,
  }) : assert(completed >= 0),
       assert(total > 0),
       assert(completed <= total);

  final String label;
  final int completed;
  final int total;
  final String icon;

  bool get isComplete => completed == total;

  double get progress => completed / total;
}

class DailyChallenges {
  const DailyChallenges({
    required this.flash,
    required this.quests,
    required this.streakDays,
    required this.streakHistory,
    required this.freezeCount,
    required this.sundayTheme,
  });

  final FlashChallenge flash;
  final List<DailyQuest> quests;
  final int streakDays;
  final List<bool> streakHistory;
  final int freezeCount;
  final String sundayTheme;
}
