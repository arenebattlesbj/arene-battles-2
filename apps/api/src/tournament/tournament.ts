import type { Side } from "@arene/contracts";
import { RuleViolation } from "../battle/errors.ts";

export type SlotsCount = 8 | 16;
export type OrganizerType = "ARENE" | "B2B_PARTNER";
export type TournamentStatus = "DRAFT" | "REGISTRATION" | "LIVE" | "ENDED" | "CANCELLED";
export type EntryStatus = "PENDING" | "PAID" | "VALIDATED" | "REJECTED" | "ELIMINATED" | "CHAMPION";
export type StageName = "ROUND_OF_16" | "QUARTERFINAL" | "SEMIFINAL" | "FINAL";
export type MatchMode = "RECORDED" | "LIVE";
export type MatchStatus = "PENDING" | "OPEN" | "REVEALED";

export interface TournamentConfig {
  slotsCount: SlotsCount;
  entryFeeFcfa: number;
  guaranteedPrizeFcfa: number;
  areneCommissionBps: number;
  b2bPackageFcfa: number;
}

export interface TournamentFinanceSummary {
  validatedCount: number;
  totalEntryCollectedFcfa: number;
  entryCommissionFcfa: number;
  entryPrizeContributionFcfa: number;
  totalPrizePoolFcfa: number;
  b2bPackageFcfa: number;
  totalAreneRevenueFcfa: number;
}

export interface BracketCandidate {
  userId: string;
  displayName: string;
  videoUrl: string | null;
  seed: number;
}

export interface BracketMatch {
  roundNumber: number;
  matchOrder: number;
  stageName: StageName;
  mode: MatchMode;
  creatorA: string | null;
  creatorB: string | null;
  videoAUrl: string | null;
  videoBUrl: string | null;
  votesA: number;
  votesB: number;
  winnerSide: Side | null;
  winnerUserId: string | null;
  status: MatchStatus;
}

export interface RecordedVoteCandidate {
  userId: string;
  deviceId: string;
  accountVerified: boolean;
}

export interface RecordedVoteResult {
  accepted: boolean;
  reason?: "NOT_VERIFIED" | "MATCH_NOT_OPEN" | "PARTICIPANT" | "ALREADY_VOTED" | "DEVICE_ALREADY_VOTED";
}

export const RECORDED_DUEL_DEFAULT_HOURS = 24;

export function validateTournamentConfig(input: TournamentConfig): void {
  if (input.slotsCount !== 8 && input.slotsCount !== 16) {
    throw new RuleViolation("SLOTS_INVALID", "Un tournoi accepte exactement 8 ou 16 candidats.");
  }
  if (!Number.isInteger(input.entryFeeFcfa) || input.entryFeeFcfa < 0) {
    throw new RuleViolation("ENTRY_FEE_INVALID", "Les frais d'inscription doivent être un entier positif en FCFA.");
  }
  if (!Number.isInteger(input.guaranteedPrizeFcfa) || input.guaranteedPrizeFcfa < 0) {
    throw new RuleViolation("PRIZE_INVALID", "La dotation garantie doit être un entier positif en FCFA.");
  }
  if (!Number.isInteger(input.areneCommissionBps) || input.areneCommissionBps < 0 || input.areneCommissionBps > 5000) {
    throw new RuleViolation("COMMISSION_INVALID", "La commission Arène doit être comprise entre 0 % et 50 %.");
  }
  if (!Number.isInteger(input.b2bPackageFcfa) || input.b2bPackageFcfa < 0) {
    throw new RuleViolation("B2B_PACKAGE_INVALID", "Le forfait B2B doit être un entier positif en FCFA.");
  }
}

/**
 * Calcule les montants financiers du tournoi en FCFA entiers :
 * - Frais d'inscription collectés -> partagés entre commission Arène (ex. 25 %) et cagnotte (75 %)
 * - Cagnotte affichée = max(dotation garantie, contribution cagnotte) ou dotation garantie + contribution selon la formule retenue.
 * Ici : la cagnotte totale additionne la dotation garantie et la part des inscriptions dédiée au prix.
 */
export function calculateTournamentFinances(config: TournamentConfig, validatedCount: number): TournamentFinanceSummary {
  validateTournamentConfig(config);
  if (!Number.isInteger(validatedCount) || validatedCount < 0) {
    throw new RuleViolation("COUNT_INVALID", "Le nombre de candidats validés doit être positif.");
  }
  const totalEntryCollectedFcfa = config.entryFeeFcfa * validatedCount;
  const entryCommissionFcfa = Math.floor((totalEntryCollectedFcfa * config.areneCommissionBps) / 10_000);
  const entryPrizeContributionFcfa = totalEntryCollectedFcfa - entryCommissionFcfa;
  const totalPrizePoolFcfa = config.guaranteedPrizeFcfa + entryPrizeContributionFcfa;
  const totalAreneRevenueFcfa = config.b2bPackageFcfa + entryCommissionFcfa;

  return {
    validatedCount,
    totalEntryCollectedFcfa,
    entryCommissionFcfa,
    entryPrizeContributionFcfa,
    totalPrizePoolFcfa,
    b2bPackageFcfa: config.b2bPackageFcfa,
    totalAreneRevenueFcfa,
  };
}

export function totalRoundsForSlots(slotsCount: SlotsCount): number {
  return slotsCount === 8 ? 3 : 4;
}

export function stageNameForRound(slotsCount: SlotsCount, roundNumber: number): StageName {
  const totalRounds = totalRoundsForSlots(slotsCount);
  if (roundNumber < 1 || roundNumber > totalRounds) {
    throw new RuleViolation("ROUND_INVALID", `Tour ${roundNumber} hors limites pour ${slotsCount} candidats.`);
  }
  const remainingFromEnd = totalRounds - roundNumber;
  if (remainingFromEnd === 0) return "FINAL";
  if (remainingFromEnd === 1) return "SEMIFINAL";
  if (remainingFromEnd === 2) return "QUARTERFINAL";
  return "ROUND_OF_16";
}

/**
 * Ordre de rencontre standard (1v8, 4v5, 2v7, 3v6 pour 8 ; idem récursif pour 16) afin que les
 * meilleures têtes de série ne se rencontrent qu'en finale.
 */
export function standardSeedOrder(slotsCount: SlotsCount): number[] {
  let order = [1, 2];
  while (order.length < slotsCount) {
    const nextSize = order.length * 2 + 1;
    const expanded: number[] = [];
    for (const seed of order) {
      expanded.push(seed, nextSize - seed);
    }
    order = expanded;
  }
  return order;
}

/**
 * Génère l'arbre complet d'élimination directe :
 * - Tour 1 immédiatement ouvert en duels enregistrés (RECORDED)
 * - Tours suivants en attente (PENDING)
 * - Finale marquée LIVE (direct synchronisé avec Cérémonie du Verdict)
 */
export function generateBracketMatches(slotsCount: SlotsCount, candidates: readonly BracketCandidate[]): BracketMatch[] {
  if (candidates.length !== slotsCount) {
    throw new RuleViolation(
      "BRACKET_INCOMPLETE",
      `Il faut exactement ${slotsCount} candidats validés pour lancer ce tournoi (actuellement ${candidates.length}).`,
    );
  }

  const ordered = [...candidates].sort((a, b) => a.seed - b.seed);
  const seenUsers = new Set<string>();
  for (const candidate of ordered) {
    if (seenUsers.has(candidate.userId)) {
      throw new RuleViolation("DUPLICATE_CANDIDATE", "Un même candidat ne peut pas occuper deux places dans le tableau.");
    }
    seenUsers.add(candidate.userId);
  }

  const seedPairing = standardSeedOrder(slotsCount);
  const totalRounds = totalRoundsForSlots(slotsCount);
  const matches: BracketMatch[] = [];

  const firstRoundMatches = slotsCount / 2;
  for (let i = 0; i < firstRoundMatches; i++) {
    const seedA = seedPairing[i * 2]!;
    const seedB = seedPairing[i * 2 + 1]!;
    const candA = ordered[seedA - 1]!;
    const candB = ordered[seedB - 1]!;
    matches.push({
      roundNumber: 1,
      matchOrder: i + 1,
      stageName: stageNameForRound(slotsCount, 1),
      mode: "RECORDED",
      creatorA: candA.userId,
      creatorB: candB.userId,
      videoAUrl: candA.videoUrl,
      videoBUrl: candB.videoUrl,
      votesA: 0,
      votesB: 0,
      winnerSide: null,
      winnerUserId: null,
      status: "OPEN",
    });
  }

  for (let round = 2; round <= totalRounds; round++) {
    const matchCount = slotsCount / Math.pow(2, round);
    const stageName = stageNameForRound(slotsCount, round);
    const mode: MatchMode = stageName === "FINAL" ? "LIVE" : "RECORDED";
    for (let order = 1; order <= matchCount; order++) {
      matches.push({
        roundNumber: round,
        matchOrder: order,
        stageName,
        mode,
        creatorA: null,
        creatorB: null,
        videoAUrl: null,
        videoBUrl: null,
        votesA: 0,
        votesB: 0,
        winnerSide: null,
        winnerUserId: null,
        status: "PENDING",
      });
    }
  }

  return matches;
}

/** Vérifie les règles d'équité D-007/D-011/D-012 avant d'enregistrer 1 vote gratuit sur un duel enregistré. */
export function evaluateRecordedVote(
  match: Pick<BracketMatch, "status" | "creatorA" | "creatorB">,
  voter: RecordedVoteCandidate,
  existingAccountVoters: ReadonlySet<string>,
  existingDeviceVoters: ReadonlySet<string>,
): RecordedVoteResult {
  if (!voter.accountVerified) {
    return { accepted: false, reason: "NOT_VERIFIED" };
  }
  if (match.status !== "OPEN") {
    return { accepted: false, reason: "MATCH_NOT_OPEN" };
  }
  if (voter.userId === match.creatorA || voter.userId === match.creatorB) {
    return { accepted: false, reason: "PARTICIPANT" };
  }
  if (existingAccountVoters.has(voter.userId)) {
    return { accepted: false, reason: "ALREADY_VOTED" };
  }
  if (existingDeviceVoters.has(voter.deviceId)) {
    return { accepted: false, reason: "DEVICE_ALREADY_VOTED" };
  }
  return { accepted: true };
}

export interface AdvancementTarget {
  nextRound: number;
  nextMatchOrder: number;
  slot: Side;
}

export function nextBracketSlot(slotsCount: SlotsCount, roundNumber: number, matchOrder: number): AdvancementTarget | null {
  const totalRounds = totalRoundsForSlots(slotsCount);
  if (roundNumber >= totalRounds) return null;
  return {
    nextRound: roundNumber + 1,
    nextMatchOrder: Math.ceil(matchOrder / 2),
    slot: matchOrder % 2 === 1 ? "A" : "B",
  };
}

/**
 * Calcule le vainqueur d'un duel d'élimination à partir des votes gratuits uniquement (les cadeaux
 * ne changent jamais le vainqueur, D-007). En cas d'égalité stricte, la régie peut trancher ou
 * désigner le camp choisi via `tiebreakWinnerSide` si nécessaire.
 */
export function resolveMatchOutcome(
  match: Pick<BracketMatch, "status" | "creatorA" | "creatorB" | "votesA" | "votesB">,
  tiebreakWinnerSide?: Side,
): { winnerSide: Side; winnerUserId: string; loserUserId: string } {
  if (match.status !== "OPEN") {
    throw new RuleViolation("MATCH_NOT_OPEN", "Ce duel n'est pas ouvert pour le verdict.");
  }
  if (!match.creatorA || !match.creatorB) {
    throw new RuleViolation("MATCH_INCOMPLETE", "Les deux candidats doivent être présents avant le verdict.");
  }

  let winnerSide: Side;
  if (match.votesA > match.votesB) {
    winnerSide = "A";
  } else if (match.votesB > match.votesA) {
    winnerSide = "B";
  } else if (tiebreakWinnerSide) {
    winnerSide = tiebreakWinnerSide;
  } else {
    throw new RuleViolation(
      "MATCH_TIE",
      "Égalité parfaite des votes : prolongez le duel ou indiquez un départage officiel.",
    );
  }

  return {
    winnerSide,
    winnerUserId: winnerSide === "A" ? match.creatorA : match.creatorB,
    loserUserId: winnerSide === "A" ? match.creatorB : match.creatorA,
  };
}
