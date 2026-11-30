import '../../duels/duels.dart';
import '../tokens.dart';
import 'verdict.dart';

enum CeremonyPhase { nominees, shadow, silence, boom, finish }

class CeremonyFrame {
  const CeremonyFrame({required this.phase, this.lightPosition});

  final CeremonyPhase phase;
  final double? lightPosition;
}

const _lightKeyframes = <(double, double)>[
  (0, 0),
  (.08, 1),
  (.14, 0),
  (.20, 1),
  (.26, 0),
  (.30, 1),
  (.34, 0),
  (.39, 1),
  (.44, 0),
  (.49, 1),
  (.54, 0),
  (.59, 1),
  (.64, 0),
  (.69, 1),
  (.76, .25),
  (.80, .75),
];

CeremonyFrame ceremonyTimeline(int elapsedMilliseconds, Verdict verdict) {
  final elapsed = elapsedMilliseconds.clamp(
    0,
    CeremonyTokens.fullDuration.inMilliseconds,
  );
  final nomineesEnd = CeremonyTokens.nomineesDuration.inMilliseconds;
  final shadowEnd = nomineesEnd + CeremonyTokens.shadowDuration.inMilliseconds;
  final silenceEnd = shadowEnd + CeremonyTokens.silenceDuration.inMilliseconds;
  final finishAt = CeremonyTokens.fullDuration.inMilliseconds;

  if (elapsed < nomineesEnd) {
    return const CeremonyFrame(phase: CeremonyPhase.nominees);
  }
  if (elapsed < shadowEnd) {
    final progress =
        (elapsed - nomineesEnd) / CeremonyTokens.shadowDuration.inMilliseconds;
    return CeremonyFrame(
      phase: CeremonyPhase.shadow,
      lightPosition: _lightPosition(progress, verdict),
    );
  }
  if (elapsed < silenceEnd) {
    return const CeremonyFrame(phase: CeremonyPhase.silence);
  }
  if (elapsed < finishAt) {
    return const CeremonyFrame(phase: CeremonyPhase.boom);
  }
  return const CeremonyFrame(phase: CeremonyPhase.finish);
}

double _lightPosition(double progress, Verdict verdict) {
  final winnerPosition = verdict.winnerCamp == DuelCamp.a ? 0.0 : 1.0;
  final loserPosition = 1 - winnerPosition;
  final points = [
    ..._lightKeyframes,
    (.84, loserPosition),
    (.89, loserPosition),
    (.92, winnerPosition * .35 + loserPosition * .65),
    (.95, loserPosition),
    (.98, winnerPosition),
    (1, winnerPosition),
  ];

  for (var index = 1; index < points.length; index++) {
    final (nextTime, nextPosition) = points[index];
    if (progress <= nextTime) {
      final (previousTime, previousPosition) = points[index - 1];
      final segmentProgress =
          (progress - previousTime) / (nextTime - previousTime);
      final easedProgress =
          segmentProgress * segmentProgress * (3 - 2 * segmentProgress);
      return previousPosition +
          (nextPosition - previousPosition) * easedProgress;
    }
  }
  return winnerPosition;
}
