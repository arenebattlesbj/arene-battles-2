import 'package:arene_mobile/features/verdict/data/fake_verdict_repository.dart';
import 'package:arene_mobile/features/verdict/domain/ceremony_timeline.dart';
import 'package:arene_mobile/features/verdict/tokens.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final verdict = FakeVerdictRepository.sampleVerdicts.first;

  test('les phases de la cérémonie se succèdent dans l’ordre', () {
    expect(ceremonyTimeline(0, verdict).phase, CeremonyPhase.nominees);
    expect(
      ceremonyTimeline(
        CeremonyTokens.nomineesDuration.inMilliseconds,
        verdict,
      ).phase,
      CeremonyPhase.shadow,
    );
    expect(
      ceremonyTimeline(
        CeremonyTokens.nomineesDuration.inMilliseconds +
            CeremonyTokens.shadowDuration.inMilliseconds,
        verdict,
      ).phase,
      CeremonyPhase.silence,
    );
    expect(
      ceremonyTimeline(
        CeremonyTokens.nomineesDuration.inMilliseconds +
            CeremonyTokens.shadowDuration.inMilliseconds +
            CeremonyTokens.silenceDuration.inMilliseconds,
        verdict,
      ).phase,
      CeremonyPhase.boom,
    );
    expect(
      ceremonyTimeline(
        CeremonyTokens.fullDuration.inMilliseconds,
        verdict,
      ).phase,
      CeremonyPhase.finish,
    );
  });

  test('la lumière termine sur le camp gagnant', () {
    final frame = ceremonyTimeline(
      CeremonyTokens.nomineesDuration.inMilliseconds +
          CeremonyTokens.shadowDuration.inMilliseconds -
          1,
      verdict,
    );
    final winnerPosition = verdict.winnerCamp.name == 'a' ? 0 : 1;
    expect(frame.lightPosition, closeTo(winnerPosition, .001));
  });

  test('la timeline est déterministe', () {
    const elapsedMilliseconds = 8250;
    expect(
      ceremonyTimeline(elapsedMilliseconds, verdict).lightPosition,
      ceremonyTimeline(elapsedMilliseconds, verdict).lightPosition,
    );
  });

  test('la lumière passe au moins six fois d’un candidat à l’autre', () {
    var previousSide = -1;
    var changes = 0;
    for (var elapsed = 4000; elapsed < 11000; elapsed += 20) {
      final position = ceremonyTimeline(elapsed, verdict).lightPosition!;
      final side = position < .5 ? 0 : 1;
      if (previousSide != -1 && side != previousSide) changes++;
      previousSide = side;
    }
    expect(changes, greaterThanOrEqualTo(6));
  });
}
