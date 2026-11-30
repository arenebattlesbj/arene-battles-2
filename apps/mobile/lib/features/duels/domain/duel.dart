enum DuelCamp { a, b }

enum DuelEmblem { creator, champion }

class DuelCandidate {
  const DuelCandidate({
    required this.id,
    required this.name,
    required this.camp,
    this.emblem = DuelEmblem.creator,
    required this.initial,
  });

  final String id;
  final String name;
  final DuelCamp camp;
  final DuelEmblem emblem;
  final String initial;
}

class Duel {
  const Duel({
    required this.id,
    required this.question,
    required this.category,
    required this.campA,
    required this.campB,
    required this.voterCount,
    this.verdictTime = '21 h',
  });

  final String id;
  final String question;
  final String category;
  final DuelCandidate campA;
  final DuelCandidate campB;
  final int voterCount;
  final String verdictTime;

  List<DuelCandidate> get candidates => [campA, campB];

  DuelCandidate? candidate(String id) =>
      candidates.where((candidate) => candidate.id == id).firstOrNull;
}
