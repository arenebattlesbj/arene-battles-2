/**
 * Valeurs du règlement d'une bataille (docs/regles-bataille.md, v0.1) et des décisions D-010 à D-012.
 * Points de départ à ajuster après les premiers tests ; le moteur ne contient aucun autre chiffre.
 */

/** Scores, parts et énergie s'expriment en entiers sur 10 000 (D-016). */
export const SCALE = 10_000;

export const REGULAR_ROUNDS = 3;
/** Points gagnés par manche : la manche 3 compte double. */
export const ROUND_WEIGHTS: readonly number[] = [1, 1, 2];
export const TIEBREAK_WEIGHT = 1;

export const PERFORMANCE_MS = 2 * 60_000;
export const TIEBREAK_PERFORMANCE_MS = 60_000;
export const VOTE_WINDOW_MS = 60_000;
export const TIEBREAK_VOTE_WINDOW_MS = 30_000;
/** Une coupure met la manche en pause jusqu'à 3 minutes, puis la régie reprend ou rejoue. */
export const PAUSE_LIMIT_MS = 3 * 60_000;

/** Ancienneté minimale d'un compte pour voter (D-011, valeur proposée : 3 jours). */
export const MIN_ACCOUNT_AGE_MS = 3 * 24 * 60 * 60_000;

export const JURY_MIN = 2;
export const JURY_MAX = 3;
export const JURY_NOTE_MAX = 10;

/** Paliers d'énergie d'une tribune, sur 10 000 (25, 50, 75 et 100 %). */
export const ENERGY_TIERS: readonly number[] = [2_500, 5_000, 7_500, 10_000];
/** Énergie apportée par un coup de tambour (valeur à régler pendant le pilote). */
export const DRUM_ENERGY = 2;
