import 'package:arene_mobile/features/duels/data/fake_duel_repository.dart';
import 'package:arene_mobile/features/duels/data/duel_repository.dart';
import 'package:arene_mobile/features/duels/domain/duel.dart';
import 'package:arene_mobile/features/duels/domain/vote_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('la tendance est invisible avant une voix enregistrée', () {
    const initial = DuelVoteState();
    const selected = DuelVoteState(
      status: DuelVoteStatus.selected,
      selectedCandidateId: 'nova',
    );

    expect(initial.trendVisible, isFalse);
    expect(selected.trendVisible, isFalse);
  });

  test('un duel refuse un second vote', () async {
    final repository = FakeDuelRepository(delay: Duration.zero);
    final duel = FakeDuelRepository.sampleDuels.first;

    await repository.submitVote(duel.id, duel.campA.id);
    await expectLater(
      repository.submitVote(duel.id, duel.campB.id),
      throwsA(isA<DuelRepositoryException>()),
    );
  });

  test('un candidat invalide ne consomme pas le vote', () async {
    final repository = FakeDuelRepository(delay: Duration.zero);
    final duel = FakeDuelRepository.sampleDuels.first;

    await expectLater(
      repository.submitVote(duel.id, 'absent'),
      throwsA(isA<DuelRepositoryException>()),
    );
    await expectLater(repository.submitVote(duel.id, duel.campA.id), completes);
  });

  test('les camps restent A à gauche et B à droite', () {
    final duel = FakeDuelRepository.sampleDuels.first;

    expect(duel.candidates, [
      isA<DuelCandidate>().having(
        (candidate) => candidate.camp,
        'camp A',
        DuelCamp.a,
      ),
      isA<DuelCandidate>().having(
        (candidate) => candidate.camp,
        'camp B',
        DuelCamp.b,
      ),
    ]);
  });
}
