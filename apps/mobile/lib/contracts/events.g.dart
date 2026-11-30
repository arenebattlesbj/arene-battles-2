// Généré par packages/contracts depuis src/schema.ts : ne pas modifier à la main.
// Pour régénérer : npm run contracts


enum Side {
  a('A'),
  b('B');

  const Side(this.value);

  /// Valeur telle qu'elle circule en JSON.
  final String value;

  static Side parse(String value) => values.firstWhere(
        (e) => e.value == value,
        orElse: () => throw FormatException('Side inconnu : $value'),
      );
}

enum RoundWinner {
  a('A'),
  b('B'),
  draw('DRAW');

  const RoundWinner(this.value);

  /// Valeur telle qu'elle circule en JSON.
  final String value;

  static RoundWinner parse(String value) => values.firstWhere(
        (e) => e.value == value,
        orElse: () => throw FormatException('RoundWinner inconnu : $value'),
      );
}

enum BattleStatus {
  draft('DRAFT'),
  scheduled('SCHEDULED'),
  preparation('PREPARATION'),
  live('LIVE'),
  ended('ENDED'),
  archived('ARCHIVED'),
  postponed('POSTPONED'),
  cancelled('CANCELLED'),
  interrupted('INTERRUPTED'),
  suspended('SUSPENDED');

  const BattleStatus(this.value);

  /// Valeur telle qu'elle circule en JSON.
  final String value;

  static BattleStatus parse(String value) => values.firstWhere(
        (e) => e.value == value,
        orElse: () => throw FormatException('BattleStatus inconnu : $value'),
      );
}

enum RoundKind {
  normal('NORMAL'),
  tiebreak('TIEBREAK');

  const RoundKind(this.value);

  /// Valeur telle qu'elle circule en JSON.
  final String value;

  static RoundKind parse(String value) => values.firstWhere(
        (e) => e.value == value,
        orElse: () => throw FormatException('RoundKind inconnu : $value'),
      );
}

enum Moment {
  creatorsEntrance('CREATORS_ENTRANCE'),
  finalCountdown('FINAL_COUNTDOWN'),
  truth('TRUTH');

  const Moment(this.value);

  /// Valeur telle qu'elle circule en JSON.
  final String value;

  static Moment parse(String value) => values.firstWhere(
        (e) => e.value == value,
        orElse: () => throw FormatException('Moment inconnu : $value'),
      );
}

enum GiftTier {
  standard('STANDARD'),
  rare('RARE'),
  legendary('LEGENDARY');

  const GiftTier(this.value);

  /// Valeur telle qu'elle circule en JSON.
  final String value;

  static GiftTier parse(String value) => values.firstWhere(
        (e) => e.value == value,
        orElse: () => throw FormatException('GiftTier inconnu : $value'),
      );
}

/// Événement envoyé par le serveur. Les officiels portent un numéro `seq`.
sealed class ArenaEvent {
  const ArenaEvent({required this.battleId, required this.at});

  final String battleId;

  /// Heure de l'horloge du serveur.
  final DateTime at;

  String get type;

  static ArenaEvent fromJson(Map<String, dynamic> json) => switch (json['type']) {
        'BATTLE_STATUS_CHANGED' => BattleStatusChanged.fromJson(json),
        'MOMENT_TRIGGERED' => MomentTriggered.fromJson(json),
        'ROUND_STARTED' => RoundStarted.fromJson(json),
        'PERFORMANCE_STARTED' => PerformanceStarted.fromJson(json),
        'VOTE_OPENED' => VoteOpened.fromJson(json),
        'VOTE_CLOSED' => VoteClosed.fromJson(json),
        'ROUND_PAUSED' => RoundPaused.fromJson(json),
        'ROUND_RESUMED' => RoundResumed.fromJson(json),
        'ROUND_REPLAYED' => RoundReplayed.fromJson(json),
        'ROUND_REVEALED' => RoundRevealed.fromJson(json),
        'CHALLENGE_POLL_OPENED' => ChallengePollOpened.fromJson(json),
        'CHALLENGE_SELECTED' => ChallengeSelected.fromJson(json),
        'ARENA_TIER_REACHED' => ArenaTierReached.fromJson(json),
        'GIFT_CONFIRMED' => GiftConfirmed.fromJson(json),
        'BATTLE_ENDED' => BattleEnded.fromJson(json),
        'SUPPORTERS_CUP_AWARDED' => SupportersCupAwarded.fromJson(json),
        'GAGE_SELECTED' => GageSelected.fromJson(json),
        'STREAM_CUT' => StreamCut.fromJson(json),
        'ENERGY_TICK' => EnergyTick.fromJson(json),
        'AUDIENCE_COUNT' => AudienceCount.fromJson(json),
        final unknown => throw FormatException('Événement inconnu : $unknown'),
      };
}

/// Événement officiel : numéroté et enregistré. Un trou dans les numéros impose une resynchronisation.
sealed class OfficialEvent extends ArenaEvent {
  const OfficialEvent({required super.battleId, required super.at, required this.seq});

  final int seq;
}

/// Événement éphémère : sans numéro, jamais enregistré.
sealed class EphemeralEvent extends ArenaEvent {
  const EphemeralEvent({required super.battleId, required super.at});
}

/// La bataille change de statut. Seul le serveur valide un changement de statut.
final class BattleStatusChanged extends OfficialEvent {
  const BattleStatusChanged({
    required super.battleId,
    required super.at,
    required super.seq,
    required this.status,
  });

  factory BattleStatusChanged.fromJson(Map<String, dynamic> json) => BattleStatusChanged(
        battleId: json['battleId'] as String,
        seq: json['seq'] as int,
        at: DateTime.parse(json['at'] as String),
        status: BattleStatus.parse(json['status'] as String),
      );

  @override
  String get type => 'BATTLE_STATUS_CHANGED';

  final BattleStatus status;
}

/// La régie déclenche un moment mis en scène (entrée des créateurs, compte à rebours final, moment de vérité).
final class MomentTriggered extends OfficialEvent {
  const MomentTriggered({
    required super.battleId,
    required super.at,
    required super.seq,
    required this.moment,
  });

  factory MomentTriggered.fromJson(Map<String, dynamic> json) => MomentTriggered(
        battleId: json['battleId'] as String,
        seq: json['seq'] as int,
        at: DateTime.parse(json['at'] as String),
        moment: Moment.parse(json['moment'] as String),
      );

  @override
  String get type => 'MOMENT_TRIGGERED';

  final Moment moment;
}

/// Une manche commence. weight vaut 2 pour la manche 3 ; kind TIEBREAK pour la manche décisive en cas d'égalité.
final class RoundStarted extends OfficialEvent {
  const RoundStarted({
    required super.battleId,
    required super.at,
    required super.seq,
    required this.round,
    required this.weight,
    required this.kind,
  });

  factory RoundStarted.fromJson(Map<String, dynamic> json) => RoundStarted(
        battleId: json['battleId'] as String,
        seq: json['seq'] as int,
        at: DateTime.parse(json['at'] as String),
        round: json['round'] as int,
        weight: json['weight'] as int,
        kind: RoundKind.parse(json['kind'] as String),
      );

  @override
  String get type => 'ROUND_STARTED';

  final int round;
  final int weight;
  final RoundKind kind;
}

/// Un créateur commence son passage, jusqu'à endsAt.
final class PerformanceStarted extends OfficialEvent {
  const PerformanceStarted({
    required super.battleId,
    required super.at,
    required super.seq,
    required this.round,
    required this.side,
    required this.endsAt,
  });

  factory PerformanceStarted.fromJson(Map<String, dynamic> json) => PerformanceStarted(
        battleId: json['battleId'] as String,
        seq: json['seq'] as int,
        at: DateTime.parse(json['at'] as String),
        round: json['round'] as int,
        side: Side.parse(json['side'] as String),
        endsAt: DateTime.parse(json['endsAt'] as String),
      );

  @override
  String get type => 'PERFORMANCE_STARTED';

  final int round;
  final Side side;
  final DateTime endsAt;
}

/// La fenêtre de vote s'ouvre jusqu'à closesAt. Seule l'horloge du serveur la ferme ; le décompte reste caché.
final class VoteOpened extends OfficialEvent {
  const VoteOpened({
    required super.battleId,
    required super.at,
    required super.seq,
    required this.round,
    required this.closesAt,
  });

  factory VoteOpened.fromJson(Map<String, dynamic> json) => VoteOpened(
        battleId: json['battleId'] as String,
        seq: json['seq'] as int,
        at: DateTime.parse(json['at'] as String),
        round: json['round'] as int,
        closesAt: DateTime.parse(json['closesAt'] as String),
      );

  @override
  String get type => 'VOTE_OPENED';

  final int round;
  final DateTime closesAt;
}

/// L'horloge du serveur ferme le vote. Tout vote reçu ensuite est refusé.
final class VoteClosed extends OfficialEvent {
  const VoteClosed({
    required super.battleId,
    required super.at,
    required super.seq,
    required this.round,
  });

  factory VoteClosed.fromJson(Map<String, dynamic> json) => VoteClosed(
        battleId: json['battleId'] as String,
        seq: json['seq'] as int,
        at: DateTime.parse(json['at'] as String),
        round: json['round'] as int,
      );

  @override
  String get type => 'VOTE_CLOSED';

  final int round;
}

/// La régie met la manche en pause (coupure d'un créateur), au plus jusqu'à resumeBy.
final class RoundPaused extends OfficialEvent {
  const RoundPaused({
    required super.battleId,
    required super.at,
    required super.seq,
    required this.round,
    required this.reason,
    required this.resumeBy,
  });

  factory RoundPaused.fromJson(Map<String, dynamic> json) => RoundPaused(
        battleId: json['battleId'] as String,
        seq: json['seq'] as int,
        at: DateTime.parse(json['at'] as String),
        round: json['round'] as int,
        reason: json['reason'] as String,
        resumeBy: DateTime.parse(json['resumeBy'] as String),
      );

  @override
  String get type => 'ROUND_PAUSED';

  final int round;
  final String reason;
  final DateTime resumeBy;
}

/// La manche reprend là où elle s'était arrêtée.
final class RoundResumed extends OfficialEvent {
  const RoundResumed({
    required super.battleId,
    required super.at,
    required super.seq,
    required this.round,
  });

  factory RoundResumed.fromJson(Map<String, dynamic> json) => RoundResumed(
        battleId: json['battleId'] as String,
        seq: json['seq'] as int,
        at: DateTime.parse(json['at'] as String),
        round: json['round'] as int,
      );

  @override
  String get type => 'ROUND_RESUMED';

  final int round;
}

/// La régie décide de rejouer la manche depuis le début.
final class RoundReplayed extends OfficialEvent {
  const RoundReplayed({
    required super.battleId,
    required super.at,
    required super.seq,
    required this.round,
  });

  factory RoundReplayed.fromJson(Map<String, dynamic> json) => RoundReplayed(
        battleId: json['battleId'] as String,
        seq: json['seq'] as int,
        at: DateTime.parse(json['at'] as String),
        round: json['round'] as int,
      );

  @override
  String get type => 'ROUND_REPLAYED';

  final int round;
}

/// Moment de vérité : résultat de la manche (DRAW si nulle), parts et scores en entiers sur 10 000, points cumulés de la bataille.
final class RoundRevealed extends OfficialEvent {
  const RoundRevealed({
    required super.battleId,
    required super.at,
    required super.seq,
    required this.round,
    required this.winner,
    required this.publicShareA,
    required this.juryShareA,
    required this.juryCounted,
    required this.scoreA,
    required this.scoreB,
    required this.pointsA,
    required this.pointsB,
  });

  factory RoundRevealed.fromJson(Map<String, dynamic> json) => RoundRevealed(
        battleId: json['battleId'] as String,
        seq: json['seq'] as int,
        at: DateTime.parse(json['at'] as String),
        round: json['round'] as int,
        winner: RoundWinner.parse(json['winner'] as String),
        publicShareA: json['publicShareA'] as int,
        juryShareA: json['juryShareA'] as int,
        juryCounted: json['juryCounted'] as bool,
        scoreA: json['scoreA'] as int,
        scoreB: json['scoreB'] as int,
        pointsA: json['pointsA'] as int,
        pointsB: json['pointsB'] as int,
      );

  @override
  String get type => 'ROUND_REVEALED';

  final int round;
  final RoundWinner winner;
  final int publicShareA;
  final int juryShareA;
  final bool juryCounted;
  final int scoreA;
  final int scoreB;
  final int pointsA;
  final int pointsB;
}

/// Le public choisit un défi parmi les options préparées par la régie, jusqu'à closesAt.
final class ChallengePollOpened extends OfficialEvent {
  const ChallengePollOpened({
    required super.battleId,
    required super.at,
    required super.seq,
    required this.pollId,
    required this.options,
    required this.closesAt,
  });

  factory ChallengePollOpened.fromJson(Map<String, dynamic> json) => ChallengePollOpened(
        battleId: json['battleId'] as String,
        seq: json['seq'] as int,
        at: DateTime.parse(json['at'] as String),
        pollId: json['pollId'] as String,
        options: (json['options'] as List<dynamic>).cast<String>(),
        closesAt: DateTime.parse(json['closesAt'] as String),
      );

  @override
  String get type => 'CHALLENGE_POLL_OPENED';

  final String pollId;
  final List<String> options;
  final DateTime closesAt;
}

/// Le défi choisi par le public, selon la règle annoncée avant la bataille.
final class ChallengeSelected extends OfficialEvent {
  const ChallengeSelected({
    required super.battleId,
    required super.at,
    required super.seq,
    required this.pollId,
    required this.option,
  });

  factory ChallengeSelected.fromJson(Map<String, dynamic> json) => ChallengeSelected(
        battleId: json['battleId'] as String,
        seq: json['seq'] as int,
        at: DateTime.parse(json['at'] as String),
        pollId: json['pollId'] as String,
        option: json['option'] as String,
      );

  @override
  String get type => 'CHALLENGE_SELECTED';

  final String pollId;
  final String option;
}

/// La tribune d'un camp franchit un palier d'énergie (25, 50, 75, 100). Le palier 100 exige assez de supporters différents (D-012).
final class ArenaTierReached extends OfficialEvent {
  const ArenaTierReached({
    required super.battleId,
    required super.at,
    required super.seq,
    required this.side,
    required this.tier,
  });

  factory ArenaTierReached.fromJson(Map<String, dynamic> json) => ArenaTierReached(
        battleId: json['battleId'] as String,
        seq: json['seq'] as int,
        at: DateTime.parse(json['at'] as String),
        side: Side.parse(json['side'] as String),
        tier: json['tier'] as int,
      );

  @override
  String get type => 'ARENA_TIER_REACHED';

  final Side side;
  final int tier;
}

/// Un cadeau est confirmé par le serveur (paiement vérifié s'il est payant). Il fait monter l'énergie, jamais le score.
final class GiftConfirmed extends OfficialEvent {
  const GiftConfirmed({
    required super.battleId,
    required super.at,
    required super.seq,
    required this.giftId,
    required this.side,
    required this.donorName,
    required this.itemCode,
    required this.giftTier,
    required this.energyGain,
  });

  factory GiftConfirmed.fromJson(Map<String, dynamic> json) => GiftConfirmed(
        battleId: json['battleId'] as String,
        seq: json['seq'] as int,
        at: DateTime.parse(json['at'] as String),
        giftId: json['giftId'] as String,
        side: Side.parse(json['side'] as String),
        donorName: json['donorName'] as String,
        itemCode: json['itemCode'] as String,
        giftTier: GiftTier.parse(json['giftTier'] as String),
        energyGain: json['energyGain'] as int,
      );

  @override
  String get type => 'GIFT_CONFIRMED';

  final String giftId;
  final Side side;
  final String donorName;
  final String itemCode;
  final GiftTier giftTier;
  final int energyGain;
}

/// Fin de la bataille : vainqueur au score officiel (jury et vote gratuit).
final class BattleEnded extends OfficialEvent {
  const BattleEnded({
    required super.battleId,
    required super.at,
    required super.seq,
    required this.winner,
    required this.pointsA,
    required this.pointsB,
    required this.decidedByTiebreak,
  });

  factory BattleEnded.fromJson(Map<String, dynamic> json) => BattleEnded(
        battleId: json['battleId'] as String,
        seq: json['seq'] as int,
        at: DateTime.parse(json['at'] as String),
        winner: Side.parse(json['winner'] as String),
        pointsA: json['pointsA'] as int,
        pointsB: json['pointsB'] as int,
        decidedByTiebreak: json['decidedByTiebreak'] as bool,
      );

  @override
  String get type => 'BATTLE_ENDED';

  final Side winner;
  final int pointsA;
  final int pointsB;
  final bool decidedByTiebreak;
}

/// Coupe des supporters : le camp qui a produit le plus d'énergie sur la bataille (D-012).
final class SupportersCupAwarded extends OfficialEvent {
  const SupportersCupAwarded({
    required super.battleId,
    required super.at,
    required super.seq,
    required this.side,
    required this.energyA,
    required this.energyB,
  });

  factory SupportersCupAwarded.fromJson(Map<String, dynamic> json) => SupportersCupAwarded(
        battleId: json['battleId'] as String,
        seq: json['seq'] as int,
        at: DateTime.parse(json['at'] as String),
        side: Side.parse(json['side'] as String),
        energyA: json['energyA'] as int,
        energyB: json['energyB'] as int,
      );

  @override
  String get type => 'SUPPORTERS_CUP_AWARDED';

  final Side side;
  final int energyA;
  final int energyB;
}

/// Le gage du perdant, choisi par le public dans la liste validée par la régie (D-013).
final class GageSelected extends OfficialEvent {
  const GageSelected({
    required super.battleId,
    required super.at,
    required super.seq,
    required this.label,
  });

  factory GageSelected.fromJson(Map<String, dynamic> json) => GageSelected(
        battleId: json['battleId'] as String,
        seq: json['seq'] as int,
        at: DateTime.parse(json['at'] as String),
        label: json['label'] as String,
      );

  @override
  String get type => 'GAGE_SELECTED';

  final String label;
}

/// La modération coupe le direct d'un créateur.
final class StreamCut extends OfficialEvent {
  const StreamCut({
    required super.battleId,
    required super.at,
    required super.seq,
    required this.side,
    required this.reason,
  });

  factory StreamCut.fromJson(Map<String, dynamic> json) => StreamCut(
        battleId: json['battleId'] as String,
        seq: json['seq'] as int,
        at: DateTime.parse(json['at'] as String),
        side: Side.parse(json['side'] as String),
        reason: json['reason'] as String,
      );

  @override
  String get type => 'STREAM_CUT';

  final Side side;
  final String reason;
}

/// Énergie des deux camps, sur 10 000. Éphémère : envoyé plusieurs fois par seconde, jamais enregistré.
final class EnergyTick extends EphemeralEvent {
  const EnergyTick({
    required super.battleId,
    required super.at,
    required this.energyA,
    required this.energyB,
  });

  factory EnergyTick.fromJson(Map<String, dynamic> json) => EnergyTick(
        battleId: json['battleId'] as String,
        at: DateTime.parse(json['at'] as String),
        energyA: json['energyA'] as int,
        energyB: json['energyB'] as int,
      );

  @override
  String get type => 'ENERGY_TICK';

  final int energyA;
  final int energyB;
}

/// Nombre de spectateurs connectés et de supporters de chaque camp. Éphémère.
final class AudienceCount extends EphemeralEvent {
  const AudienceCount({
    required super.battleId,
    required super.at,
    required this.viewers,
    required this.supportersA,
    required this.supportersB,
  });

  factory AudienceCount.fromJson(Map<String, dynamic> json) => AudienceCount(
        battleId: json['battleId'] as String,
        at: DateTime.parse(json['at'] as String),
        viewers: json['viewers'] as int,
        supportersA: json['supportersA'] as int,
        supportersB: json['supportersB'] as int,
      );

  @override
  String get type => 'AUDIENCE_COUNT';

  final int viewers;
  final int supportersA;
  final int supportersB;
}
