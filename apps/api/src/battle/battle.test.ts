import { parseEvent, type Side } from "@arene/contracts";
import assert from "node:assert/strict";
import { test } from "node:test";
import { Battle, type BattleSetup, type ConfirmedGift, type Voter } from "./battle.ts";
import { RuleViolation } from "./errors.ts";
import * as rules from "./rules.ts";

class Clock {
  private t = Date.parse("2026-11-06T20:00:00Z");
  readonly now = () => new Date(this.t);
  advance(ms: number) {
    this.t += ms;
  }
}

const longAgo = new Date("2026-01-01T00:00:00Z");
const voter = (i: number, extra: Partial<Voter> = {}): Voter => ({
  userId: `u${i}`,
  deviceId: `d${i}`,
  accountVerified: true,
  accountCreatedAt: longAgo,
  ...extra,
});
const crowd = (n: number) => Array.from({ length: n }, (_, i) => voter(i));

function liveBattle(clock: Clock, extra: Partial<BattleSetup> = {}): Battle {
  const battle = new Battle({
    battleId: "b-1",
    creators: { A: "sena", B: "bio" },
    jurors: ["j1", "j2", "j3"],
    finalTierMinSupporters: 3,
    now: clock.now,
    ...extra,
  });
  battle.openPreparation();
  battle.start();
  return battle;
}

/** Joue les deux passages : tous les spectateurs donnés regardent les deux. */
function performances(battle: Battle, clock: Clock, watchers: Voter[], duration = rules.PERFORMANCE_MS) {
  battle.startPerformance("A");
  for (const v of watchers) battle.markWatching(v.userId, "A");
  clock.advance(duration);
  battle.startPerformance("B");
  for (const v of watchers) battle.markWatching(v.userId, "B");
  clock.advance(duration);
}

/** Une manche normale complète : votes, notes du jury, fermeture par l'horloge, moment de vérité. */
function playRound(battle: Battle, clock: Clock, votesA: number, votesB: number, jury: [number, number][], onVoting?: () => void) {
  const voters = crowd(votesA + votesB);
  battle.startRound();
  performances(battle, clock, voters);
  battle.openVote();
  onVoting?.();
  voters.forEach((v, i) => assert.deepEqual(battle.submitVote(v, i < votesA ? "A" : "B"), { accepted: true }));
  jury.forEach(([a, b], i) => battle.submitJuryScore(`j${i + 1}`, a, b));
  clock.advance(rules.VOTE_WINDOW_MS);
  assert.ok(battle.closeVoteIfDue());
  return battle.reveal();
}

function playTiebreak(battle: Battle, clock: Clock, votesA: number, votesB: number) {
  const voters = crowd(votesA + votesB);
  battle.startRound();
  performances(battle, clock, voters, rules.TIEBREAK_PERFORMANCE_MS);
  battle.openVote();
  voters.forEach((v, i) => battle.submitVote(v, i < votesA ? "A" : "B"));
  clock.advance(rules.TIEBREAK_VOTE_WINDOW_MS);
  battle.closeVoteIfDue();
  return battle.reveal();
}

const lionFor = (side: Side, donorId: string, energyGain = 3000): ConfirmedGift => ({
  giftId: `g-${donorId}`,
  side,
  donorId,
  donorName: donorId,
  itemCode: "lion_royal",
  giftTier: "LEGENDARY",
  energyGain,
});

/** La bataille du simulateur : Bio gagne la manche 1, Sèna les manches 2 et 3 (la 3 vaut 2 points). */
function simulatorBattle(clock: Clock, withGifts: boolean): Battle {
  const battle = liveBattle(clock);
  playRound(battle, clock, 46, 54, [[7, 8], [8, 8], [7, 9]]);
  playRound(battle, clock, 57, 43, [[9, 7], [8, 7], [9, 8]], () => {
    if (withGifts) for (const donor of ["aicha", "awa", "ali"]) battle.confirmGift(lionFor("B", donor));
  });
  playRound(battle, clock, 61, 39, [[9, 8], [9, 7], [8, 7]]);
  return battle;
}

test("une bataille complète : Sèna gagne 3 à 1, le camp bleu gagne la Coupe des supporters", () => {
  const clock = new Clock();
  const battle = simulatorBattle(clock, true);
  assert.deepEqual(battle.score, { A: 3, B: 1 });
  assert.deepEqual(battle.outcome, { decided: true, winner: "A", needsTiebreak: false });
  battle.end();
  assert.equal(battle.currentStatus, "ENDED");
  const tail = battle.eventsAfter(0).slice(-3);
  assert.deepEqual(tail.map((e) => e.type), ["BATTLE_ENDED", "SUPPORTERS_CUP_AWARDED", "BATTLE_STATUS_CHANGED"]);
  assert.deepEqual(
    tail.map((e) => ("winner" in e ? e.winner : "side" in e ? e.side : e.type)),
    ["A", "B", "BATTLE_STATUS_CHANGED"],
  );
});

test("les cadeaux et l'énergie ne changent jamais les points", () => {
  const withGifts = simulatorBattle(new Clock(), true);
  const withoutGifts = simulatorBattle(new Clock(), false);
  assert.deepEqual(withGifts.score, withoutGifts.score);
});

test("le vote est caché : voter n'émet aucun événement (D-010)", () => {
  const clock = new Clock();
  const battle = liveBattle(clock);
  const voters = crowd(20);
  battle.startRound();
  performances(battle, clock, voters);
  battle.openVote();
  const before = battle.lastSeq;
  for (const v of voters) battle.submitVote(v, "A");
  assert.equal(battle.lastSeq, before);
});

test("les votes refusés : compte non vérifié, compte récent, participant, doublon, même appareil, passage manqué", () => {
  const clock = new Clock();
  const battle = liveBattle(clock);
  const regular = crowd(3);
  const late = voter(9);
  battle.startRound();
  battle.startPerformance("A");
  for (const v of regular) battle.markWatching(v.userId, "A");
  clock.advance(rules.PERFORMANCE_MS);
  battle.startPerformance("B");
  for (const v of [...regular, late]) battle.markWatching(v.userId, "B");
  clock.advance(rules.PERFORMANCE_MS);
  battle.openVote();

  const refusal = (v: Voter) => {
    const result = battle.submitVote(v, "A");
    return result.accepted ? "accepted" : result.reason;
  };
  assert.equal(refusal(voter(20, { accountVerified: false })), "NOT_VERIFIED");
  assert.equal(refusal(voter(21, { accountCreatedAt: new Date(clock.now().getTime() - 60_000) })), "ACCOUNT_TOO_RECENT");
  assert.equal(refusal(voter(22, { userId: "sena" })), "PARTICIPANT");
  assert.equal(refusal(voter(23, { userId: "j2" })), "PARTICIPANT");
  assert.equal(refusal(late), "MISSED_PERFORMANCE");
  assert.equal(refusal(regular[0]!), "accepted");
  assert.equal(refusal(regular[0]!), "ALREADY_VOTED");
  assert.equal(refusal({ ...regular[1]!, deviceId: "d0" }), "DEVICE_ALREADY_VOTED");
});

test("seule l'horloge du serveur ferme le vote ; un vote à l'heure de fermeture est refusé", () => {
  const clock = new Clock();
  const battle = liveBattle(clock);
  const voters = crowd(2);
  battle.startRound();
  performances(battle, clock, voters);
  battle.openVote();
  clock.advance(rules.VOTE_WINDOW_MS - 1);
  assert.equal(battle.closeVoteIfDue(), false);
  assert.deepEqual(battle.submitVote(voters[0]!, "A"), { accepted: true });
  clock.advance(1);
  assert.deepEqual(battle.submitVote(voters[1]!, "B"), { accepted: false, reason: "VOTE_CLOSED" });
  assert.equal(battle.closeVoteIfDue(), true);
});

test("le jury : membres seulement, notes entières de 0 à 10, toutes requises avant le moment de vérité", () => {
  const clock = new Clock();
  const battle = liveBattle(clock);
  battle.startRound();
  performances(battle, clock, []);
  battle.openVote();
  assert.throws(() => battle.submitJuryScore("intrus", 5, 5), { code: "NOT_A_JUROR" });
  assert.throws(() => battle.submitJuryScore("j1", 11, 5), { code: "JURY_NOTE" });
  assert.throws(() => battle.submitJuryScore("j1", 7.5, 5), { code: "JURY_NOTE" });
  battle.submitJuryScore("j1", 7, 8);
  battle.submitJuryScore("j2", 6, 9);
  clock.advance(rules.VOTE_WINDOW_MS);
  battle.closeVoteIfDue();
  assert.throws(() => battle.reveal(), { code: "JURY_INCOMPLETE" });
});

test("sans jury, le public décide seul et les notes de jury sont refusées", () => {
  const clock = new Clock();
  const battle = liveBattle(clock, { jurors: [] });
  const voters = crowd(4);
  battle.startRound();
  performances(battle, clock, voters);
  battle.openVote();
  voters.forEach((voter, index) => battle.submitVote(voter, index < 3 ? "A" : "B"));
  assert.throws(
    () => battle.submitJuryScore("j1", 0, 10),
    { code: "NO_JURY", message: "Cette bataille se joue au vote du public seul." },
  );
  clock.advance(rules.VOTE_WINDOW_MS);
  assert.ok(battle.closeVoteIfDue());
  const result = battle.reveal();
  assert.deepEqual(result, { winner: "A", publicShareA: 7500, juryShareA: 5000, scoreA: 7500, scoreB: 2500 });
  const revealed = battle.eventsAfter(0).find((event) => event.type === "ROUND_REVEALED");
  assert.ok(revealed && parseEvent(revealed));
  assert.equal(revealed.juryCounted, false);
});

test("égalité 2 à 2 : manche décisive au vote du public seul, puis fin de la bataille", () => {
  const clock = new Clock();
  const battle = liveBattle(clock);
  const sena: [number, number][] = [[9, 6], [9, 6], [9, 6]];
  const bio: [number, number][] = [[6, 9], [6, 9], [6, 9]];
  playRound(battle, clock, 60, 40, sena);
  playRound(battle, clock, 60, 40, sena);
  playRound(battle, clock, 40, 60, bio); // la manche 3 vaut 2 points : 2 à 2
  assert.deepEqual(battle.outcome, { decided: false, winner: null, needsTiebreak: true });
  assert.throws(() => battle.end(), { code: "BATTLE_NOT_DECIDED" });

  battle.startRound();
  performances(battle, clock, crowd(10), rules.TIEBREAK_PERFORMANCE_MS);
  battle.openVote();
  assert.throws(() => battle.submitJuryScore("j1", 10, 0), { code: "NO_JURY_IN_TIEBREAK" });
  for (const [i, v] of crowd(10).entries()) battle.submitVote(v, i < 3 ? "A" : "B");
  clock.advance(rules.TIEBREAK_VOTE_WINDOW_MS);
  battle.closeVoteIfDue();
  assert.equal(battle.reveal().winner, "B");
  battle.end();
  const ended = battle.eventsAfter(0).find((e) => e.type === "BATTLE_ENDED");
  assert.deepEqual(ended && { winner: ended.winner, decidedByTiebreak: ended.decidedByTiebreak }, { winner: "B", decidedByTiebreak: true });
});

test("une manche décisive nulle se rejoue (D-019)", () => {
  const clock = new Clock();
  const battle = liveBattle(clock);
  playRound(battle, clock, 60, 40, [[9, 6], [9, 6], [9, 6]]);
  playRound(battle, clock, 60, 40, [[9, 6], [9, 6], [9, 6]]);
  playRound(battle, clock, 40, 60, [[6, 9], [6, 9], [6, 9]]);
  assert.equal(playTiebreak(battle, clock, 5, 5).winner, null);
  const revealed = battle.eventsAfter(0).filter((e) => e.type === "ROUND_REVEALED").at(-1);
  assert.equal(revealed && revealed.winner, "DRAW");
  assert.equal(battle.outcome.needsTiebreak, true);
  assert.equal(playTiebreak(battle, clock, 6, 4).winner, "A");
  assert.equal(battle.outcome.winner, "A");
});

test("pause pendant le vote : votes conservés, fenêtre rouverte pour la durée restante", () => {
  const clock = new Clock();
  const battle = liveBattle(clock);
  const voters = crowd(4);
  battle.startRound();
  performances(battle, clock, voters);
  battle.openVote();
  battle.submitVote(voters[0]!, "A");
  clock.advance(20_000);
  battle.pause("Coupure de la vidéo de Bio");
  assert.deepEqual(battle.submitVote(voters[1]!, "A"), { accepted: false, reason: "VOTE_CLOSED" });
  clock.advance(2 * 60_000);
  battle.resume();
  const reopened = battle.eventsAfter(0).at(-1);
  assert.equal(reopened?.type, "VOTE_OPENED");
  assert.equal(reopened && "closesAt" in reopened && reopened.closesAt, new Date(clock.now().getTime() + 40_000).toISOString());
  for (const v of voters.slice(1)) battle.submitVote(v, "B");
  for (const juror of ["j1", "j2", "j3"]) battle.submitJuryScore(juror, 5, 5);
  clock.advance(40_000);
  assert.ok(battle.closeVoteIfDue());
  assert.equal(battle.reveal().publicShareA, 2500); // 1 voix A gardée + 3 voix B
});

test("pendant une pause, la manche n'avance pas : ni passage suivant, ni ouverture du vote", () => {
  const clock = new Clock();
  const battle = liveBattle(clock);
  battle.startRound();
  battle.startPerformance("A");
  battle.pause("Coupure de la vidéo de Bio");
  assert.throws(() => battle.startPerformance("B"), { code: "ROUND_PAUSED" });
  battle.resume();
  battle.startPerformance("B");
  battle.pause("Coupure de la vidéo de Sèna");
  assert.throws(() => battle.openVote(), { code: "ROUND_PAUSED" });
  battle.resume();
  battle.openVote();
});

test("rejouer une manche efface ses votes et ses notes (D-019)", () => {
  const clock = new Clock();
  const battle = liveBattle(clock);
  const voters = crowd(5);
  battle.startRound();
  performances(battle, clock, voters);
  battle.openVote();
  for (const v of voters) battle.submitVote(v, "A");
  battle.replay();
  assert.equal(battle.eventsAfter(0).at(-1)?.type, "ROUND_REPLAYED");
  performances(battle, clock, voters);
  battle.openVote();
  for (const v of voters) assert.deepEqual(battle.submitVote(v, "B"), { accepted: true });
  for (const juror of ["j1", "j2", "j3"]) battle.submitJuryScore(juror, 5, 5);
  clock.advance(rules.VOTE_WINDOW_MS);
  battle.closeVoteIfDue();
  assert.equal(battle.reveal().publicShareA, 0);
});

test("énergie : paliers annoncés, palier 100 % réservé à la foule, tambour sans effet sur les points", () => {
  const clock = new Clock();
  const battle = liveBattle(clock);
  battle.confirmGift(lionFor("B", "aicha", 20000));
  const tiers = () => battle.eventsAfter(0).flatMap((e) => (e.type === "ARENA_TIER_REACHED" ? [e.tier] : []));
  assert.deepEqual(tiers(), [25, 50, 75]);
  battle.drum("koffi", "B");
  battle.drum("tchabi", "B");
  assert.deepEqual(tiers(), [25, 50, 75, 100]);
  assert.deepEqual(battle.energyTick(), { type: "ENERGY_TICK", battleId: "b-1", at: clock.now().toISOString(), energyA: 0, energyB: 10000 });
  assert.deepEqual(battle.score, { A: 0, B: 0 });
});

test("événements numérotés 1, 2, 3… sans trou, tous conformes au contrat ; resynchronisation", () => {
  const clock = new Clock();
  const battle = simulatorBattle(clock, true);
  battle.end();
  const all = battle.eventsAfter(0);
  assert.deepEqual(all.map((e) => e.seq), all.map((_, i) => i + 1));
  for (const event of all) parseEvent(event);
  const revealed = all.find((event) => event.type === "ROUND_REVEALED");
  assert.ok(revealed && revealed.juryCounted);
  assert.equal(battle.eventsAfter(5)[0]?.seq, 6);
  assert.equal(battle.eventsAfter(battle.lastSeq).length, 0);
});

test("ordre imposé : statut LIVE pour jouer, A avant B, pas de nouvelle manche avant la révélation", () => {
  const clock = new Clock();
  const battle = new Battle({ battleId: "b-2", creators: { A: "sena", B: "bio" }, jurors: ["j1", "j2"], finalTierMinSupporters: 1, now: clock.now });
  assert.throws(() => battle.startRound(), { code: "WRONG_STATUS" });
  battle.openPreparation();
  battle.start();
  battle.startRound();
  assert.throws(() => battle.startPerformance("B"), { code: "PERFORMANCE_ORDER" });
  assert.throws(() => battle.openVote(), { code: "VOTE_TOO_EARLY" });
  assert.throws(() => battle.startRound(), { code: "ROUND_IN_PROGRESS" });
});

test("le jury est facultatif, sinon compte 2 ou 3 personnes différentes", () => {
  const clock = new Clock();
  assert.doesNotThrow(
    () => new Battle({ battleId: "b", creators: { A: "a", B: "b" }, jurors: [], finalTierMinSupporters: 1, now: clock.now }),
  );
  for (const jurors of [["j1"], ["j1", "j2", "j3", "j4"], ["j1", "j1"]]) {
    assert.throws(
      () => new Battle({ battleId: "b", creators: { A: "a", B: "b" }, jurors, finalTierMinSupporters: 1, now: clock.now }),
      (error: unknown) => error instanceof RuleViolation && error.code === "JURY_SIZE",
    );
  }
});
