abstract final class CeremonyTokens {
  static const nomineesSeconds = 4;
  static const shadowSeconds = 7;
  static const silenceSeconds = 1;
  static const boomSeconds = 4;
  static const nomineesDuration = Duration(seconds: nomineesSeconds);
  static const shadowDuration = Duration(seconds: shadowSeconds);
  static const silenceDuration = Duration(seconds: silenceSeconds);
  static const boomDuration = Duration(seconds: boomSeconds);
  static const startDelay = Duration(seconds: 2);

  static const fullDuration = Duration(
    seconds: nomineesSeconds + shadowSeconds + silenceSeconds + boomSeconds,
  );
}
