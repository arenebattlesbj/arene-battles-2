enum SeasonTalent { dance, music, comedy, fashion, cooking }

extension SeasonTalentLabel on SeasonTalent {
  String get label => switch (this) {
    SeasonTalent.dance => 'Danse',
    SeasonTalent.music => 'Musique',
    SeasonTalent.comedy => 'Humour',
    SeasonTalent.fashion => 'Mode',
    SeasonTalent.cooking => 'Cuisine',
  };
}

class SeasonCreator {
  const SeasonCreator({
    required this.name,
    required this.points,
    required this.talent,
    this.isChampion = false,
  });

  final String name;
  final int points;
  final SeasonTalent talent;
  final bool isChampion;
}

class SeasonMatch {
  const SeasonMatch({
    required this.creatorA,
    required this.creatorB,
    this.winner,
    this.isLive = false,
    this.scheduledAt,
  });

  final SeasonCreator creatorA;
  final SeasonCreator creatorB;
  final SeasonCreator? winner;
  final bool isLive;
  final String? scheduledAt;
}

class SeasonTribe {
  const SeasonTribe({
    required this.creatorName,
    required this.activeSupporters,
    required this.energy,
  });

  final String creatorName;
  final int activeSupporters;
  final int energy;
}

class SeasonRankingEntry {
  const SeasonRankingEntry({
    required this.rank,
    required this.name,
    required this.points,
    required this.talent,
    this.isChampion = false,
  });

  final int rank;
  final String name;
  final int points;
  final SeasonTalent talent;
  final bool isChampion;
}

List<SeasonMatch> advanceSeasonRound(List<SeasonMatch> matches) {
  if (matches.isEmpty || matches.any((match) => match.winner == null)) {
    return const [];
  }
  final winners = matches.map((match) => match.winner!).toList();
  return [
    for (var index = 0; index + 1 < winners.length; index += 2)
      SeasonMatch(creatorA: winners[index], creatorB: winners[index + 1]),
  ];
}

List<SeasonTribe> sortSeasonTribes(List<SeasonTribe> tribes) =>
    List<SeasonTribe>.unmodifiable(
      [...tribes]..sort((a, b) {
        final byParticipation = b.activeSupporters.compareTo(
          a.activeSupporters,
        );
        return byParticipation != 0
            ? byParticipation
            : b.energy.compareTo(a.energy);
      }),
    );
