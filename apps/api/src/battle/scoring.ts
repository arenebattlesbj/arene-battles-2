import type { Side } from "@arene/contracts";
import { SCALE } from "./rules.ts";

/** Résultat d'une manche. Parts et scores en entiers sur 10 000 ; winner null pour une manche nulle. */
export interface RoundResult {
  winner: Side | null;
  publicShareA: number;
  juryShareA: number;
  scoreA: number;
  scoreB: number;
}

export interface RoundTally {
  votesA: number;
  votesB: number;
  /** Somme des notes du jury (chaque juré note A et B sur 10). */
  juryA: number;
  juryB: number;
  /** Vote du public seul : manche décisive ou bataille sans jury. */
  publicOnly: boolean;
}

/** Part de A sur 10 000. À égalité, ou sans aucune voix, 5 000. */
export function shareA(a: number, b: number): number {
  const total = a + b;
  return total === 0 ? SCALE / 2 : Math.round((a * SCALE) / total);
}

/**
 * Le public décide seul par défaut ; le jury pèse 50 % uniquement pour un événement spécial (D-025).
 *
 * Le vainqueur est décidé par une comparaison exacte en nombres entiers, sans arrondi ; les scores
 * affichés sont ensuite arrondis sans jamais contredire le vainqueur. En mode public seul, les voix
 * départagent la manche ; dans un événement spécial, les notes du jury départagent ensuite (D-019).
 */
export function roundResult(tally: RoundTally): RoundResult {
  const { votesA, votesB, juryA, juryB, publicOnly } = tally;
  const [pubA, pubTotal] = votesA + votesB === 0 ? [1, 2] : [votesA, votesA + votesB];
  const [jurA, jurTotal] = juryA + juryB === 0 ? [1, 2] : [juryA, juryA + juryB];

  // Signe de (part de A) − (part de B), multiplié par des dénominateurs positifs.
  const margin = publicOnly ? 2 * pubA - pubTotal : pubA * jurTotal + jurA * pubTotal - pubTotal * jurTotal;
  const winner = margin > 0 ? "A" : margin < 0 ? "B" : breakTie(votesA - votesB, publicOnly ? 0 : juryA - juryB);

  const publicShareA = shareA(votesA, votesB);
  const juryShareA = publicOnly ? SCALE / 2 : shareA(juryA, juryB);
  let scoreA = publicOnly ? publicShareA : Math.round((publicShareA + juryShareA) / 2);
  if (winner === "A") scoreA = Math.max(scoreA, SCALE / 2 + 1);
  else if (winner === "B") scoreA = Math.min(scoreA, SCALE / 2 - 1);
  else scoreA = SCALE / 2;

  return { winner, publicShareA, juryShareA, scoreA, scoreB: SCALE - scoreA };
}

function breakTie(voteMargin: number, juryMargin: number): Side | null {
  if (voteMargin !== 0) return voteMargin > 0 ? "A" : "B";
  if (juryMargin !== 0) return juryMargin > 0 ? "A" : "B";
  return null;
}
