import '../domain/duel.dart';
import '../domain/vote_state.dart';
import 'duel_repository.dart';

class FakeDuelRepository implements DuelRepository {
  FakeDuelRepository({
    this.delay = const Duration(milliseconds: 400),
    this.submitFailure,
  });

  final Duration delay;
  final String? submitFailure;
  final Set<String> _votedDuelIds = {};

  static const sampleDuels = <Duel>[
    Duel(
      id: 'dance',
      question: 'Qui a livré la meilleure danse ?',
      category: 'Danse',
      campA: DuelCandidate(
        id: 'zenith',
        name: 'Zenith',
        camp: DuelCamp.a,
        initial: 'Z',
      ),
      campB: DuelCandidate(
        id: 'nova',
        name: 'Nova',
        camp: DuelCamp.b,
        initial: 'N',
      ),
      voterCount: 12418,
    ),
    Duel(
      id: 'chant',
      question: 'Quelle voix t’a le plus marqué ?',
      category: 'Chant',
      campA: DuelCandidate(
        id: 'afi',
        name: 'Afi',
        camp: DuelCamp.a,
        initial: 'A',
      ),
      campB: DuelCandidate(
        id: 'kessi',
        name: 'Kessi',
        camp: DuelCamp.b,
        initial: 'K',
      ),
      voterCount: 8204,
    ),
    Duel(
      id: 'style',
      question: 'Quel style représente le mieux Cotonou ?',
      category: 'Style',
      campA: DuelCandidate(
        id: 'mika',
        name: 'Mika',
        camp: DuelCamp.a,
        initial: 'M',
      ),
      campB: DuelCandidate(
        id: 'sena',
        name: 'Sena',
        camp: DuelCamp.b,
        initial: 'S',
      ),
      voterCount: 6931,
    ),
    Duel(
      id: 'humour',
      question: 'Qui t’a fait le plus rire ?',
      category: 'Humour',
      campA: DuelCandidate(
        id: 'tino',
        name: 'Tino',
        camp: DuelCamp.a,
        initial: 'T',
      ),
      campB: DuelCandidate(
        id: 'dara',
        name: 'Dara',
        camp: DuelCamp.b,
        initial: 'D',
      ),
      voterCount: 5102,
    ),
    Duel(
      id: 'cuisine',
      question: 'Quel plat mérite la victoire ?',
      category: 'Cuisine',
      campA: DuelCandidate(
        id: 'yemi',
        name: 'Yemi',
        camp: DuelCamp.a,
        initial: 'Y',
      ),
      campB: DuelCandidate(
        id: 'nora',
        name: 'Nora',
        camp: DuelCamp.b,
        initial: 'N',
      ),
      voterCount: 4327,
    ),
  ];

  @override
  Future<List<Duel>> fetchDuels() async {
    await Future<void>.delayed(delay);
    return List.unmodifiable(sampleDuels);
  }

  @override
  Future<VoteReceipt> submitVote(String duelId, String candidateId) async {
    await Future<void>.delayed(delay);
    if (submitFailure case final message?) {
      throw DuelRepositoryException(message);
    }
    final duel = sampleDuels.where((item) => item.id == duelId).firstOrNull;
    if (duel == null || duel.candidate(candidateId) == null) {
      throw const DuelRepositoryException(
        'Ce vote ne peut pas être enregistré.',
      );
    }
    if (!_votedDuelIds.add(duelId)) {
      throw const DuelRepositoryException('Tu as déjà voté pour ce duel.');
    }
    return const VoteReceipt(
      time: '20 h 41',
      number: 48213,
      campAPercentage: 52,
      campBPercentage: 48,
    );
  }
}
