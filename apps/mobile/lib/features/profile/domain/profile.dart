enum ProfileTab { showcase, badges, votes }

enum BadgeFamily { creator, voter, tribe }

class EarnedTitle {
  const EarnedTitle({required this.name, required this.isSeasonChampion});

  final String name;
  final bool isSeasonChampion;
}

class ProfileTrophy {
  const ProfileTrophy({
    required this.name,
    required this.image,
    required this.seasonDate,
    required this.earned,
  });

  final String name;
  final String image;
  final String seasonDate;
  final bool earned;
}

class ProfileBadge {
  const ProfileBadge({
    required this.name,
    required this.image,
    required this.family,
    required this.rarity,
    required this.condition,
    required this.earned,
  });

  final String name;
  final String image;
  final BadgeFamily family;
  final String rarity;
  final String condition;
  final bool earned;
}

class ProfileVote {
  const ProfileVote({
    required this.category,
    required this.candidateA,
    required this.candidateB,
    required this.result,
    this.isPending = false,
  });

  final String category;
  final String candidateA;
  final String candidateB;
  final String result;
  final bool isPending;
}

class UserProfile {
  const UserProfile({
    required this.name,
    required this.initial,
    required this.title,
    required this.earnedTitles,
    required this.followers,
    required this.following,
    required this.flair,
    required this.decidingVotes,
    required this.streakDays,
    required this.trophies,
    required this.badges,
    required this.votes,
    this.verified = false,
    this.tribeName = 'Tribu Zenith',
    this.tribeSupporters = 12418,
  });

  final String name;
  final String initial;
  final EarnedTitle title;
  final List<EarnedTitle> earnedTitles;
  final int followers;
  final int following;
  final int flair;
  final int decidingVotes;
  final int streakDays;
  final List<ProfileTrophy> trophies;
  final List<ProfileBadge> badges;
  final List<ProfileVote> votes;
  final bool verified;
  final String tribeName;
  final int tribeSupporters;
}

class CreatorProfile {
  const CreatorProfile({
    required this.id,
    required this.name,
    required this.initial,
    required this.category,
    required this.followers,
    required this.publicationCount,
    required this.likes,
    required this.presentation,
    required this.publications,
    this.badges = const [],
    this.trophies = const [],
    this.verified = false,
    this.tribeName = 'Tribu Zenith',
    this.tribeSupporters = 12418,
    this.duelCount = 0,
    this.seasons = 0,
  });

  final String id;
  final String name;
  final String initial;
  final String category;
  final String followers;
  final int publicationCount;
  final String likes;
  final String presentation;
  final List<String> publications;
  final List<ProfileBadge> badges;
  final List<ProfileTrophy> trophies;
  final bool verified;
  final String tribeName;
  final int tribeSupporters;
  final int duelCount;
  final int seasons;
}
