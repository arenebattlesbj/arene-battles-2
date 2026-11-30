import '../../duels/duels.dart';

class Verdict {
  const Verdict({
    required this.duel,
    required this.winner,
    required this.loser,
    required this.voteMargin,
    required this.viewerVotedForWinner,
  }) : assert(voteMargin >= 0),
       assert(winner != loser);

  final Duel duel;
  final DuelCandidate winner;
  final DuelCandidate loser;
  final int voteMargin;
  final bool viewerVotedForWinner;

  DuelCamp get winnerCamp => winner.camp;
  DuelCamp get loserCamp => loser.camp;
}
