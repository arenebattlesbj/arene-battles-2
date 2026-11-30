/**
 * Source unique des événements que le serveur envoie au téléphone (Flutter), à l'arène (Unity)
 * et à la régie (Next.js). Seul le serveur émet ces événements : les clients ne font qu'afficher.
 *
 * - Officiels : numérotés par `seq` (unique et croissant par bataille, à partir de 1) et enregistrés
 *   en base. Un client qui voit un trou dans les numéros se resynchronise.
 * - Éphémères : ticks d'énergie et d'audience, sans `seq`, jamais enregistrés.
 * - Le décompte des votes n'est jamais diffusé en direct : le résultat n'apparaît qu'au moment de
 *   vérité, dans ROUND_REVEALED (D-010).
 * - Scores et parts : entiers sur 10 000 (D-016). L'énergie et les cadeaux ne touchent jamais le score.
 *
 * Après toute modification : `pnpm --filter @arene/contracts generate`.
 */

export const enums = {
  Side: ["A", "B"],
  /** Vainqueur d'une manche : une manche peut être nulle (aucun point). */
  RoundWinner: ["A", "B", "DRAW"],
  BattleStatus: [
    "DRAFT",
    "SCHEDULED",
    "PREPARATION",
    "LIVE",
    "ENDED",
    "ARCHIVED",
    "POSTPONED",
    "CANCELLED",
    "INTERRUPTED",
    "SUSPENDED",
  ],
  RoundKind: ["NORMAL", "TIEBREAK"],
  Moment: ["CREATORS_ENTRANCE", "FINAL_COUNTDOWN", "TRUTH"],
  GiftTier: ["STANDARD", "RARE", "LEGENDARY"],
} as const satisfies Record<string, readonly string[]>;

export type EnumName = keyof typeof enums;

export type FieldKind =
  | "int" // entier ; scores et parts sur 10 000
  | "string"
  | "bool"
  | "timestamp" // date ISO 8601 de l'horloge du serveur
  | "string[]"
  | { readonly enum: EnumName };

export interface EventSpec {
  readonly description: string;
  readonly official: boolean;
  readonly fields: Readonly<Record<string, FieldKind>>;
}

/** Champs communs, avant les champs propres à chaque événement. */
export const officialEnvelope = { battleId: "string", seq: "int", at: "timestamp" } as const satisfies Record<string, FieldKind>;
export const ephemeralEnvelope = { battleId: "string", at: "timestamp" } as const satisfies Record<string, FieldKind>;

const side = { enum: "Side" } as const;

export const events = {
  BATTLE_STATUS_CHANGED: {
    description: "La bataille change de statut. Seul le serveur valide un changement de statut.",
    official: true,
    fields: { status: { enum: "BattleStatus" } },
  },
  MOMENT_TRIGGERED: {
    description: "La régie déclenche un moment mis en scène (entrée des créateurs, compte à rebours final, moment de vérité).",
    official: true,
    fields: { moment: { enum: "Moment" } },
  },
  ROUND_STARTED: {
    description: "Une manche commence. weight vaut 2 pour la manche 3 ; kind TIEBREAK pour la manche décisive en cas d'égalité.",
    official: true,
    fields: { round: "int", weight: "int", kind: { enum: "RoundKind" } },
  },
  PERFORMANCE_STARTED: {
    description: "Un créateur commence son passage, jusqu'à endsAt.",
    official: true,
    fields: { round: "int", side, endsAt: "timestamp" },
  },
  VOTE_OPENED: {
    description: "La fenêtre de vote s'ouvre jusqu'à closesAt. Seule l'horloge du serveur la ferme ; le décompte reste caché.",
    official: true,
    fields: { round: "int", closesAt: "timestamp" },
  },
  VOTE_CLOSED: {
    description: "L'horloge du serveur ferme le vote. Tout vote reçu ensuite est refusé.",
    official: true,
    fields: { round: "int" },
  },
  ROUND_PAUSED: {
    description: "La régie met la manche en pause (coupure d'un créateur), au plus jusqu'à resumeBy.",
    official: true,
    fields: { round: "int", reason: "string", resumeBy: "timestamp" },
  },
  ROUND_RESUMED: {
    description: "La manche reprend là où elle s'était arrêtée.",
    official: true,
    fields: { round: "int" },
  },
  ROUND_REPLAYED: {
    description: "La régie décide de rejouer la manche depuis le début.",
    official: true,
    fields: { round: "int" },
  },
  ROUND_REVEALED: {
    description: "Moment de vérité : résultat de la manche (DRAW si nulle), parts et scores en entiers sur 10 000, points cumulés de la bataille.",
    official: true,
    fields: {
      round: "int",
      winner: { enum: "RoundWinner" },
      publicShareA: "int",
      juryShareA: "int",
      juryCounted: "bool",
      scoreA: "int",
      scoreB: "int",
      pointsA: "int",
      pointsB: "int",
    },
  },
  CHALLENGE_POLL_OPENED: {
    description: "Le public choisit un défi parmi les options préparées par la régie, jusqu'à closesAt.",
    official: true,
    fields: { pollId: "string", options: "string[]", closesAt: "timestamp" },
  },
  CHALLENGE_SELECTED: {
    description: "Le défi choisi par le public, selon la règle annoncée avant la bataille.",
    official: true,
    fields: { pollId: "string", option: "string" },
  },
  ARENA_TIER_REACHED: {
    description: "La tribune d'un camp franchit un palier d'énergie (25, 50, 75, 100). Le palier 100 exige assez de supporters différents (D-012).",
    official: true,
    fields: { side, tier: "int" },
  },
  GIFT_CONFIRMED: {
    description: "Un cadeau est confirmé par le serveur (paiement vérifié s'il est payant). Il fait monter l'énergie, jamais le score.",
    official: true,
    fields: {
      giftId: "string",
      side,
      donorName: "string",
      itemCode: "string",
      giftTier: { enum: "GiftTier" },
      energyGain: "int",
    },
  },
  BATTLE_ENDED: {
    description: "Fin de la bataille : vainqueur au score officiel (jury et vote gratuit).",
    official: true,
    fields: { winner: side, pointsA: "int", pointsB: "int", decidedByTiebreak: "bool" },
  },
  SUPPORTERS_CUP_AWARDED: {
    description: "Coupe des supporters : le camp qui a produit le plus d'énergie sur la bataille (D-012).",
    official: true,
    fields: { side, energyA: "int", energyB: "int" },
  },
  GAGE_SELECTED: {
    description: "Le gage du perdant, choisi par le public dans la liste validée par la régie (D-013).",
    official: true,
    fields: { label: "string" },
  },
  STREAM_CUT: {
    description: "La modération coupe le direct d'un créateur.",
    official: true,
    fields: { side, reason: "string" },
  },
  ENERGY_TICK: {
    description: "Énergie des deux camps, sur 10 000. Éphémère : envoyé plusieurs fois par seconde, jamais enregistré.",
    official: false,
    fields: { energyA: "int", energyB: "int" },
  },
  AUDIENCE_COUNT: {
    description: "Nombre de spectateurs connectés et de supporters de chaque camp. Éphémère.",
    official: false,
    fields: { viewers: "int", supportersA: "int", supportersB: "int" },
  },
} as const satisfies Record<string, EventSpec>;

export type EventTypeName = keyof typeof events;
