import type { BattleStatus, EphemeralEvent, GiftTier, Moment, OfficialEvent, Side } from "@arene/contracts";
import { EnergyGauge } from "./energy.ts";
import { RuleViolation } from "./errors.ts";
import { EventLog } from "./event-log.ts";
import * as rules from "./rules.ts";
import { roundResult, type RoundResult } from "./scoring.ts";

export interface BattleSetup {
  battleId: string;
  /** Identifiants des deux créateurs. */
  creators: Readonly<Record<Side, string>>;
  /** Aucun juré, ou 2 à 3 jurés pour un événement spécial (D-025). */
  jurors: readonly string[];
  /** Supporters différents exigés pour ouvrir le palier 100 % d'une tribune (D-012). */
  finalTierMinSupporters: number;
  /** Horloge du serveur : la seule qui compte. */
  now: () => Date;
}

export interface Voter {
  userId: string;
  deviceId: string;
  accountVerified: boolean;
  accountCreatedAt: Date;
}

export type VoteRefusal =
  | "NOT_VERIFIED"
  | "ACCOUNT_TOO_RECENT"
  | "PARTICIPANT"
  | "VOTE_CLOSED"
  | "ALREADY_VOTED"
  | "DEVICE_ALREADY_VOTED"
  | "MISSED_PERFORMANCE";

export type VoteResult = { accepted: true } | { accepted: false; reason: VoteRefusal };

export interface ConfirmedGift {
  giftId: string;
  side: Side;
  donorId: string;
  donorName: string;
  itemCode: string;
  giftTier: GiftTier;
  energyGain: number;
}

export interface Outcome {
  decided: boolean;
  winner: Side | null;
  needsTiebreak: boolean;
}

type RoundPhase = "READY" | "PERFORMING_A" | "PERFORMING_B" | "VOTING" | "VOTE_CLOSED" | "REVEALED";

interface RoundState {
  number: number;
  kind: "NORMAL" | "TIEBREAK";
  weight: number;
  phase: RoundPhase;
  paused: { from: RoundPhase; voteRemainingMs: number } | null;
  watched: Record<Side, Set<string>>;
  votes: Map<string, Side>;
  devices: Set<string>;
  jury: Map<string, { a: number; b: number }>;
  voteClosesAt: number | null;
  result: RoundResult | null;
}

/**
 * Une bataille, de la préparation au résultat. Le moteur applique le règlement et émet les événements
 * officiels ; il ne connaît ni la base de données, ni le réseau. La régie l'appelle par commandes,
 * les spectateurs par actions (vote, tambour), et un minuteur par closeVoteIfDue().
 *
 * Le vote reste caché : voter n'émet aucun événement, le résultat n'apparaît qu'à reveal() (D-010).
 * L'énergie et les cadeaux ne touchent jamais les points.
 */
export class Battle {
  private status: BattleStatus = "SCHEDULED";
  private readonly log: EventLog;
  private readonly rounds: RoundState[] = [];
  private readonly energy: Record<Side, EnergyGauge>;
  private readonly points: Record<Side, number> = { A: 0, B: 0 };
  private readonly setup: BattleSetup;

  constructor(setup: BattleSetup) {
    const juryCount = setup.jurors.length;
    if (
      (juryCount !== 0 && (juryCount < rules.JURY_MIN || juryCount > rules.JURY_MAX)) ||
      new Set(setup.jurors).size !== juryCount
    ) {
      throw new RuleViolation("JURY_SIZE", `Il faut aucun juré, ou 2 ou 3 personnes différentes ; reçu ${juryCount}.`);
    }
    this.setup = setup;
    this.log = new EventLog(setup.battleId, setup.now);
    this.energy = { A: new EnergyGauge(setup.finalTierMinSupporters), B: new EnergyGauge(setup.finalTierMinSupporters) };
  }

  get currentStatus(): BattleStatus {
    return this.status;
  }

  get score(): Readonly<Record<Side, number>> {
    return { ...this.points };
  }

  get lastSeq(): number {
    return this.log.lastSeq;
  }

  /** Numéro de la manche en cours (0 avant la première). */
  get currentRound(): number {
    return this.rounds.at(-1)?.number ?? 0;
  }

  /** Événements officiels de numéro supérieur à seq : un client qui a vu un trou se resynchronise. */
  eventsAfter(seq: number): readonly OfficialEvent[] {
    return this.log.after(seq);
  }

  // ---------------------------------------------------------------- statut

  openPreparation(): void {
    this.requireStatus("SCHEDULED");
    this.setStatus("PREPARATION");
  }

  start(): void {
    this.requireStatus("PREPARATION");
    this.setStatus("LIVE");
  }

  triggerMoment(moment: Moment): void {
    this.requireStatus("LIVE");
    this.log.official("MOMENT_TRIGGERED", { moment });
  }

  // ---------------------------------------------------------------- manches

  startRound(): void {
    this.requireStatus("LIVE");
    const previous = this.rounds.at(-1);
    if (previous && previous.phase !== "REVEALED") {
      throw new RuleViolation("ROUND_IN_PROGRESS", `La manche ${previous.number} n'est pas terminée.`);
    }
    const number = this.rounds.length + 1;
    let kind: RoundState["kind"] = "NORMAL";
    let weight = rules.ROUND_WEIGHTS[number - 1] ?? rules.TIEBREAK_WEIGHT;
    if (number > rules.REGULAR_ROUNDS) {
      if (!this.outcome.needsTiebreak) throw new RuleViolation("BATTLE_DECIDED", "La bataille est déjà décidée : pas de manche décisive.");
      kind = "TIEBREAK";
      weight = rules.TIEBREAK_WEIGHT;
    }
    this.rounds.push({
      number,
      kind,
      weight,
      phase: "READY",
      paused: null,
      watched: { A: new Set(), B: new Set() },
      votes: new Map(),
      devices: new Set(),
      jury: new Map(),
      voteClosesAt: null,
      result: null,
    });
    this.log.official("ROUND_STARTED", { round: number, weight, kind });
  }

  /** A passe toujours avant B. */
  startPerformance(side: Side): void {
    const round = this.activeRound();
    this.requireNotPaused(round);
    const expected: RoundPhase = side === "A" ? "READY" : "PERFORMING_A";
    if (round.phase !== expected) {
      throw new RuleViolation("PERFORMANCE_ORDER", `Le passage de ${side} ne peut pas commencer maintenant (${round.phase}).`);
    }
    const duration = round.kind === "TIEBREAK" ? rules.TIEBREAK_PERFORMANCE_MS : rules.PERFORMANCE_MS;
    round.phase = side === "A" ? "PERFORMING_A" : "PERFORMING_B";
    this.log.official("PERFORMANCE_STARTED", { round: round.number, side, endsAt: this.isoIn(duration) });
  }

  /** Le spectateur regarde le passage en cours. Sans les deux passages, son vote ne compte pas (D-011). */
  markWatching(userId: string, side: Side): boolean {
    const round = this.rounds.at(-1);
    if (!round || round.paused || round.phase !== `PERFORMING_${side}`) return false;
    round.watched[side].add(userId);
    return true;
  }

  openVote(): void {
    const round = this.activeRound();
    this.requireNotPaused(round);
    if (round.phase !== "PERFORMING_B") {
      throw new RuleViolation("VOTE_TOO_EARLY", "Le vote s'ouvre après le passage des deux créateurs.");
    }
    const window = round.kind === "TIEBREAK" ? rules.TIEBREAK_VOTE_WINDOW_MS : rules.VOTE_WINDOW_MS;
    round.phase = "VOTING";
    round.voteClosesAt = this.nowMs() + window;
    this.log.official("VOTE_OPENED", { round: round.number, closesAt: new Date(round.voteClosesAt).toISOString() });
  }

  /** Vote gratuit, un par compte et par téléphone et par manche, dans la fenêtre de l'horloge serveur. */
  submitVote(voter: Voter, side: Side): VoteResult {
    const round = this.rounds.at(-1);
    const refuse = (reason: VoteRefusal): VoteResult => ({ accepted: false, reason });
    if (!voter.accountVerified) return refuse("NOT_VERIFIED");
    if (this.nowMs() - voter.accountCreatedAt.getTime() < rules.MIN_ACCOUNT_AGE_MS) return refuse("ACCOUNT_TOO_RECENT");
    if (this.isParticipant(voter.userId)) return refuse("PARTICIPANT");
    if (!round || round.phase !== "VOTING" || round.paused || this.nowMs() >= (round.voteClosesAt ?? 0)) return refuse("VOTE_CLOSED");
    if (round.votes.has(voter.userId)) return refuse("ALREADY_VOTED");
    if (round.devices.has(voter.deviceId)) return refuse("DEVICE_ALREADY_VOTED");
    if (!round.watched.A.has(voter.userId) || !round.watched.B.has(voter.userId)) return refuse("MISSED_PERFORMANCE");
    round.votes.set(voter.userId, side);
    round.devices.add(voter.deviceId);
    return { accepted: true };
  }

  /** Annule un vote accepté que le serveur n'a pas pu enregistrer en base : un vote n'existe qu'une fois écrit. */
  withdrawVote(voter: Voter): void {
    const round = this.rounds.at(-1);
    if (!round || !round.votes.has(voter.userId)) return;
    round.votes.delete(voter.userId);
    round.devices.delete(voter.deviceId);
  }

  /** Appelé par le minuteur du serveur : ferme le vote quand son heure est passée. */
  closeVoteIfDue(): boolean {
    const round = this.rounds.at(-1);
    if (!round || round.phase !== "VOTING" || round.paused || this.nowMs() < (round.voteClosesAt ?? Infinity)) return false;
    round.phase = "VOTE_CLOSED";
    this.log.official("VOTE_CLOSED", { round: round.number });
    return true;
  }

  /** Notes du jury sur 10, après les deux passages ; un juré peut corriger jusqu'au moment de vérité. */
  submitJuryScore(jurorId: string, scoreA: number, scoreB: number): void {
    const round = this.activeRound();
    if (this.setup.jurors.length === 0) {
      throw new RuleViolation("NO_JURY", "Cette bataille se joue au vote du public seul.");
    }
    if (!this.setup.jurors.includes(jurorId)) throw new RuleViolation("NOT_A_JUROR", `${jurorId} ne fait pas partie du jury.`);
    if (round.kind === "TIEBREAK") throw new RuleViolation("NO_JURY_IN_TIEBREAK", "La manche décisive se joue au vote du public seul.");
    if (round.phase !== "VOTING" && round.phase !== "VOTE_CLOSED") {
      throw new RuleViolation("JURY_TOO_EARLY", "Le jury note après le passage des deux créateurs.");
    }
    for (const note of [scoreA, scoreB]) {
      if (!Number.isInteger(note) || note < 0 || note > rules.JURY_NOTE_MAX) {
        throw new RuleViolation("JURY_NOTE", `Une note du jury est un entier de 0 à 10, reçu ${note}.`);
      }
    }
    round.jury.set(jurorId, { a: scoreA, b: scoreB });
  }

  /** Moment de vérité : calcule la manche, attribue ses points et la révèle. */
  reveal(): RoundResult {
    const round = this.activeRound();
    if (round.phase !== "VOTE_CLOSED") throw new RuleViolation("VOTE_NOT_CLOSED", "Le résultat se révèle après la fermeture du vote.");
    if (round.kind === "NORMAL" && this.setup.jurors.length > 0 && round.jury.size < this.setup.jurors.length) {
      throw new RuleViolation("JURY_INCOMPLETE", `Il manque ${this.setup.jurors.length - round.jury.size} note(s) du jury.`);
    }
    const votes = [...round.votes.values()];
    const notes = [...round.jury.values()];
    const result = roundResult({
      votesA: votes.filter((s) => s === "A").length,
      votesB: votes.filter((s) => s === "B").length,
      juryA: notes.reduce((sum, n) => sum + n.a, 0),
      juryB: notes.reduce((sum, n) => sum + n.b, 0),
      publicOnly: round.kind === "TIEBREAK" || this.setup.jurors.length === 0,
    });
    if (result.winner) this.points[result.winner] += round.weight;
    round.result = result;
    round.phase = "REVEALED";
    this.log.official("ROUND_REVEALED", {
      round: round.number,
      winner: result.winner ?? "DRAW",
      publicShareA: result.publicShareA,
      juryShareA: result.juryShareA,
      juryCounted: round.kind === "NORMAL" && this.setup.jurors.length > 0,
      scoreA: result.scoreA,
      scoreB: result.scoreB,
      pointsA: this.points.A,
      pointsB: this.points.B,
    });
    return result;
  }

  // ---------------------------------------------------------------- incidents

  /** Coupure d'un créateur : pause d'au plus 3 minutes. Les votes déjà enregistrés sont conservés. */
  pause(reason: string): void {
    const round = this.activeRound();
    if (round.paused || !["PERFORMING_A", "PERFORMING_B", "VOTING"].includes(round.phase)) {
      throw new RuleViolation("CANNOT_PAUSE", `La manche ne peut pas être mise en pause (${round.phase}).`);
    }
    const voteRemainingMs = round.phase === "VOTING" ? Math.max(0, (round.voteClosesAt ?? 0) - this.nowMs()) : 0;
    round.paused = { from: round.phase, voteRemainingMs };
    this.log.official("ROUND_PAUSED", { round: round.number, reason, resumeBy: this.isoIn(rules.PAUSE_LIMIT_MS) });
  }

  /** Reprise. Si la pause a coupé un vote, la fenêtre est rouverte pour la durée restante. */
  resume(): void {
    const round = this.activeRound();
    if (!round.paused) throw new RuleViolation("NOT_PAUSED", "La manche n'est pas en pause.");
    const { from, voteRemainingMs } = round.paused;
    round.paused = null;
    this.log.official("ROUND_RESUMED", { round: round.number });
    if (from === "VOTING") {
      round.voteClosesAt = this.nowMs() + voteRemainingMs;
      this.log.official("VOTE_OPENED", { round: round.number, closesAt: new Date(round.voteClosesAt).toISOString() });
    }
  }

  /** La régie rejoue la manche depuis le début : passages, votes et notes de cette manche sont effacés (D-019). */
  replay(): void {
    const round = this.activeRound();
    if (round.phase === "REVEALED") throw new RuleViolation("ROUND_REVEALED", "Une manche révélée ne se rejoue pas.");
    Object.assign(round, {
      phase: "READY",
      paused: null,
      watched: { A: new Set(), B: new Set() },
      votes: new Map(),
      devices: new Set(),
      jury: new Map(),
      voteClosesAt: null,
    } satisfies Partial<RoundState>);
    this.log.official("ROUND_REPLAYED", { round: round.number });
  }

  // ---------------------------------------------------------------- énergie et cadeaux

  /** Coup de tambour d'un supporter. La limite de fréquence (anti-robots) est appliquée en amont. */
  drum(userId: string, side: Side): void {
    this.requireStatus("LIVE");
    this.addEnergy(side, userId, rules.DRUM_ENERGY);
  }

  /** Cadeau déjà vérifié (paiement confirmé s'il est payant). Il fait monter l'énergie, jamais les points. */
  confirmGift(gift: ConfirmedGift): void {
    this.requireStatus("LIVE");
    const { donorId, ...fields } = gift;
    this.log.official("GIFT_CONFIRMED", fields);
    this.addEnergy(gift.side, donorId, gift.energyGain);
  }

  /** Niveau des deux jauges, à diffuser plusieurs fois par seconde (éphémère, sans numéro). */
  energyTick(): Extract<EphemeralEvent, { type: "ENERGY_TICK" }> {
    return this.log.ephemeral("ENERGY_TICK", { energyA: this.energy.A.value, energyB: this.energy.B.value });
  }

  // ---------------------------------------------------------------- fin

  get outcome(): Outcome {
    const revealed = this.rounds.filter((r) => r.phase === "REVEALED").length;
    const allPlayed = revealed === this.rounds.length && revealed >= rules.REGULAR_ROUNDS;
    if (!allPlayed) return { decided: false, winner: null, needsTiebreak: false };
    if (this.points.A === this.points.B) return { decided: false, winner: null, needsTiebreak: true };
    return { decided: true, winner: this.points.A > this.points.B ? "A" : "B", needsTiebreak: false };
  }

  /** Fin de la bataille : vainqueur au score officiel, puis Coupe des supporters (D-012). */
  end(): void {
    this.requireStatus("LIVE");
    const { decided, winner } = this.outcome;
    if (!decided || !winner) throw new RuleViolation("BATTLE_NOT_DECIDED", "La bataille n'a pas encore de vainqueur.");
    this.log.official("BATTLE_ENDED", {
      winner,
      pointsA: this.points.A,
      pointsB: this.points.B,
      decidedByTiebreak: this.rounds.some((r) => r.kind === "TIEBREAK"),
    });
    const cup = this.supportersCup();
    if (cup) this.log.official("SUPPORTERS_CUP_AWARDED", { side: cup, energyA: this.energy.A.total, energyB: this.energy.B.total });
    this.setStatus("ENDED");
  }

  // ---------------------------------------------------------------- outils

  /** Le camp qui a produit le plus d'énergie ; à égalité, celui qui a le plus de supporters ; sinon aucun. */
  private supportersCup(): Side | null {
    const { A, B } = this.energy;
    if (A.total !== B.total) return A.total > B.total ? "A" : "B";
    if (A.supporters !== B.supporters) return A.supporters > B.supporters ? "A" : "B";
    return null;
  }

  private addEnergy(side: Side, contributorId: string, amount: number): void {
    for (const tier of this.energy[side].add(contributorId, amount)) {
      this.log.official("ARENA_TIER_REACHED", { side, tier: (tier * 100) / rules.SCALE });
    }
  }

  private isParticipant(userId: string): boolean {
    return userId === this.setup.creators.A || userId === this.setup.creators.B || this.setup.jurors.includes(userId);
  }

  private activeRound(): RoundState {
    this.requireStatus("LIVE");
    const round = this.rounds.at(-1);
    if (!round) throw new RuleViolation("NO_ROUND", "Aucune manche n'a commencé.");
    return round;
  }

  /** Pendant une pause, la manche n'avance pas : la régie reprend ou rejoue d'abord. */
  private requireNotPaused(round: RoundState): void {
    if (round.paused) throw new RuleViolation("ROUND_PAUSED", "La manche est en pause : la reprendre ou la rejouer d'abord.");
  }

  private requireStatus(expected: BattleStatus): void {
    if (this.status !== expected) {
      throw new RuleViolation("WRONG_STATUS", `Commande impossible : la bataille est ${this.status}, il faut ${expected}.`);
    }
  }

  private setStatus(status: BattleStatus): void {
    this.status = status;
    this.log.official("BATTLE_STATUS_CHANGED", { status });
  }

  private nowMs(): number {
    return this.setup.now().getTime();
  }

  private isoIn(ms: number): string {
    return new Date(this.nowMs() + ms).toISOString();
  }
}
