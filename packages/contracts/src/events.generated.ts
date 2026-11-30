// Généré par packages/contracts depuis src/schema.ts : ne pas modifier à la main.
// Pour régénérer : npm run contracts

export type Side = "A" | "B";
export type RoundWinner = "A" | "B" | "DRAW";
export type BattleStatus = "DRAFT" | "SCHEDULED" | "PREPARATION" | "LIVE" | "ENDED" | "ARCHIVED" | "POSTPONED" | "CANCELLED" | "INTERRUPTED" | "SUSPENDED";
export type RoundKind = "NORMAL" | "TIEBREAK";
export type Moment = "CREATORS_ENTRANCE" | "FINAL_COUNTDOWN" | "TRUTH";
export type GiftTier = "STANDARD" | "RARE" | "LEGENDARY";

/** La bataille change de statut. Seul le serveur valide un changement de statut. */
export interface BattleStatusChanged {
  readonly type: "BATTLE_STATUS_CHANGED";
  readonly battleId: string;
  readonly seq: number;
  readonly at: string;
  readonly status: BattleStatus;
}

/** La régie déclenche un moment mis en scène (entrée des créateurs, compte à rebours final, moment de vérité). */
export interface MomentTriggered {
  readonly type: "MOMENT_TRIGGERED";
  readonly battleId: string;
  readonly seq: number;
  readonly at: string;
  readonly moment: Moment;
}

/** Une manche commence. weight vaut 2 pour la manche 3 ; kind TIEBREAK pour la manche décisive en cas d'égalité. */
export interface RoundStarted {
  readonly type: "ROUND_STARTED";
  readonly battleId: string;
  readonly seq: number;
  readonly at: string;
  readonly round: number;
  readonly weight: number;
  readonly kind: RoundKind;
}

/** Un créateur commence son passage, jusqu'à endsAt. */
export interface PerformanceStarted {
  readonly type: "PERFORMANCE_STARTED";
  readonly battleId: string;
  readonly seq: number;
  readonly at: string;
  readonly round: number;
  readonly side: Side;
  readonly endsAt: string;
}

/** La fenêtre de vote s'ouvre jusqu'à closesAt. Seule l'horloge du serveur la ferme ; le décompte reste caché. */
export interface VoteOpened {
  readonly type: "VOTE_OPENED";
  readonly battleId: string;
  readonly seq: number;
  readonly at: string;
  readonly round: number;
  readonly closesAt: string;
}

/** L'horloge du serveur ferme le vote. Tout vote reçu ensuite est refusé. */
export interface VoteClosed {
  readonly type: "VOTE_CLOSED";
  readonly battleId: string;
  readonly seq: number;
  readonly at: string;
  readonly round: number;
}

/** La régie met la manche en pause (coupure d'un créateur), au plus jusqu'à resumeBy. */
export interface RoundPaused {
  readonly type: "ROUND_PAUSED";
  readonly battleId: string;
  readonly seq: number;
  readonly at: string;
  readonly round: number;
  readonly reason: string;
  readonly resumeBy: string;
}

/** La manche reprend là où elle s'était arrêtée. */
export interface RoundResumed {
  readonly type: "ROUND_RESUMED";
  readonly battleId: string;
  readonly seq: number;
  readonly at: string;
  readonly round: number;
}

/** La régie décide de rejouer la manche depuis le début. */
export interface RoundReplayed {
  readonly type: "ROUND_REPLAYED";
  readonly battleId: string;
  readonly seq: number;
  readonly at: string;
  readonly round: number;
}

/** Moment de vérité : résultat de la manche (DRAW si nulle), parts et scores en entiers sur 10 000, points cumulés de la bataille. */
export interface RoundRevealed {
  readonly type: "ROUND_REVEALED";
  readonly battleId: string;
  readonly seq: number;
  readonly at: string;
  readonly round: number;
  readonly winner: RoundWinner;
  readonly publicShareA: number;
  readonly juryShareA: number;
  readonly juryCounted: boolean;
  readonly scoreA: number;
  readonly scoreB: number;
  readonly pointsA: number;
  readonly pointsB: number;
}

/** Le public choisit un défi parmi les options préparées par la régie, jusqu'à closesAt. */
export interface ChallengePollOpened {
  readonly type: "CHALLENGE_POLL_OPENED";
  readonly battleId: string;
  readonly seq: number;
  readonly at: string;
  readonly pollId: string;
  readonly options: readonly string[];
  readonly closesAt: string;
}

/** Le défi choisi par le public, selon la règle annoncée avant la bataille. */
export interface ChallengeSelected {
  readonly type: "CHALLENGE_SELECTED";
  readonly battleId: string;
  readonly seq: number;
  readonly at: string;
  readonly pollId: string;
  readonly option: string;
}

/** La tribune d'un camp franchit un palier d'énergie (25, 50, 75, 100). Le palier 100 exige assez de supporters différents (D-012). */
export interface ArenaTierReached {
  readonly type: "ARENA_TIER_REACHED";
  readonly battleId: string;
  readonly seq: number;
  readonly at: string;
  readonly side: Side;
  readonly tier: number;
}

/** Un cadeau est confirmé par le serveur (paiement vérifié s'il est payant). Il fait monter l'énergie, jamais le score. */
export interface GiftConfirmed {
  readonly type: "GIFT_CONFIRMED";
  readonly battleId: string;
  readonly seq: number;
  readonly at: string;
  readonly giftId: string;
  readonly side: Side;
  readonly donorName: string;
  readonly itemCode: string;
  readonly giftTier: GiftTier;
  readonly energyGain: number;
}

/** Fin de la bataille : vainqueur au score officiel (jury et vote gratuit). */
export interface BattleEnded {
  readonly type: "BATTLE_ENDED";
  readonly battleId: string;
  readonly seq: number;
  readonly at: string;
  readonly winner: Side;
  readonly pointsA: number;
  readonly pointsB: number;
  readonly decidedByTiebreak: boolean;
}

/** Coupe des supporters : le camp qui a produit le plus d'énergie sur la bataille (D-012). */
export interface SupportersCupAwarded {
  readonly type: "SUPPORTERS_CUP_AWARDED";
  readonly battleId: string;
  readonly seq: number;
  readonly at: string;
  readonly side: Side;
  readonly energyA: number;
  readonly energyB: number;
}

/** Le gage du perdant, choisi par le public dans la liste validée par la régie (D-013). */
export interface GageSelected {
  readonly type: "GAGE_SELECTED";
  readonly battleId: string;
  readonly seq: number;
  readonly at: string;
  readonly label: string;
}

/** La modération coupe le direct d'un créateur. */
export interface StreamCut {
  readonly type: "STREAM_CUT";
  readonly battleId: string;
  readonly seq: number;
  readonly at: string;
  readonly side: Side;
  readonly reason: string;
}

/** Énergie des deux camps, sur 10 000. Éphémère : envoyé plusieurs fois par seconde, jamais enregistré. */
export interface EnergyTick {
  readonly type: "ENERGY_TICK";
  readonly battleId: string;
  readonly at: string;
  readonly energyA: number;
  readonly energyB: number;
}

/** Nombre de spectateurs connectés et de supporters de chaque camp. Éphémère. */
export interface AudienceCount {
  readonly type: "AUDIENCE_COUNT";
  readonly battleId: string;
  readonly at: string;
  readonly viewers: number;
  readonly supportersA: number;
  readonly supportersB: number;
}

export type OfficialEvent =
  | BattleStatusChanged
  | MomentTriggered
  | RoundStarted
  | PerformanceStarted
  | VoteOpened
  | VoteClosed
  | RoundPaused
  | RoundResumed
  | RoundReplayed
  | RoundRevealed
  | ChallengePollOpened
  | ChallengeSelected
  | ArenaTierReached
  | GiftConfirmed
  | BattleEnded
  | SupportersCupAwarded
  | GageSelected
  | StreamCut;

export type EphemeralEvent =
  | EnergyTick
  | AudienceCount;

export type ArenaEvent = OfficialEvent | EphemeralEvent;

export type ArenaEventType = ArenaEvent["type"];
