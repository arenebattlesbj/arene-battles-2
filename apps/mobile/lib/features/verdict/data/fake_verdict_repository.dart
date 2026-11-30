import '../../duels/duels.dart';
import '../domain/verdict.dart';
import 'verdict_repository.dart';

class FakeVerdictRepository implements VerdictRepository {
  static final sampleVerdicts = <Verdict>[
    Verdict(
      duel: FakeDuelRepository.sampleDuels[0],
      winner: FakeDuelRepository.sampleDuels[0].campB,
      loser: FakeDuelRepository.sampleDuels[0].campA,
      voteMargin: 214,
      viewerVotedForWinner: true,
    ),
    Verdict(
      duel: FakeDuelRepository.sampleDuels[1],
      winner: FakeDuelRepository.sampleDuels[1].campA,
      loser: FakeDuelRepository.sampleDuels[1].campB,
      voteMargin: 83,
      viewerVotedForWinner: false,
    ),
    Verdict(
      duel: FakeDuelRepository.sampleDuels[2],
      winner: FakeDuelRepository.sampleDuels[2].campA,
      loser: FakeDuelRepository.sampleDuels[2].campB,
      voteMargin: 127,
      viewerVotedForWinner: true,
    ),
  ];

  @override
  Future<List<Verdict>> fetchDayVerdicts() async =>
      List.unmodifiable(sampleVerdicts);
}
