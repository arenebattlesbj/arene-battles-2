import assert from "node:assert/strict";
import { test } from "node:test";
import { RuleViolation } from "../battle/errors.ts";
import {
  calculateTournamentFinances,
  evaluateRecordedVote,
  generateBracketMatches,
  nextBracketSlot,
  resolveMatchOutcome,
  standardSeedOrder,
  type BracketCandidate,
} from "./tournament.ts";

function candidates(count: 8 | 16): BracketCandidate[] {
  return Array.from({ length: count }, (_, idx) => ({
    userId: `c${idx + 1}`,
    displayName: `Créateur ${idx + 1}`,
    videoUrl: `https://cdn.arene.bj/videos/c${idx + 1}.mp4`,
    seed: idx + 1,
  }));
}

test("ordre des têtes de série : 1 vs 8 et 2 vs 7 aux extrémités opposées du tableau (8 et 16)", () => {
  assert.deepEqual(standardSeedOrder(8), [1, 8, 4, 5, 2, 7, 3, 6]);
  assert.deepEqual(standardSeedOrder(16), [1, 16, 8, 9, 4, 13, 5, 12, 2, 15, 7, 10, 3, 14, 6, 11]);
});

test("génère un tableau de 8 candidats : 4 quarts enregistrés ouverts, 2 demies et 1 finale en direct", () => {
  const matches = generateBracketMatches(8, candidates(8));
  assert.equal(matches.length, 7);

  const quarters = matches.filter((m) => m.roundNumber === 1);
  const semis = matches.filter((m) => m.roundNumber === 2);
  const final = matches.filter((m) => m.roundNumber === 3);

  assert.equal(quarters.length, 4);
  assert.ok(quarters.every((m) => m.stageName === "QUARTERFINAL" && m.mode === "RECORDED" && m.status === "OPEN"));
  assert.deepEqual(
    quarters.map((m) => [m.creatorA, m.creatorB]),
    [
      ["c1", "c8"],
      ["c4", "c5"],
      ["c2", "c7"],
      ["c3", "c6"],
    ],
  );

  assert.equal(semis.length, 2);
  assert.ok(semis.every((m) => m.stageName === "SEMIFINAL" && m.mode === "RECORDED" && m.status === "PENDING"));
  assert.equal(final.length, 1);
  assert.equal(final[0]!.stageName, "FINAL");
  assert.equal(final[0]!.mode, "LIVE");
  assert.equal(final[0]!.status, "PENDING");
});

test("génère un tableau de 16 candidats avec huitièmes -> quarts -> demies -> finale LIVE", () => {
  const matches = generateBracketMatches(16, candidates(16));
  assert.equal(matches.length, 15);
  assert.equal(matches.filter((m) => m.stageName === "ROUND_OF_16").length, 8);
  assert.equal(matches.filter((m) => m.stageName === "QUARTERFINAL").length, 4);
  assert.equal(matches.filter((m) => m.stageName === "SEMIFINAL").length, 2);
  assert.equal(matches.filter((m) => m.stageName === "FINAL" && m.mode === "LIVE").length, 1);
});

test("calcul financier exact en FCFA entiers (inscriptions, commission Arène 25 %, cagnotte et forfait B2B)", () => {
  const summary = calculateTournamentFinances(
    {
      slotsCount: 16,
      entryFeeFcfa: 2000,
      guaranteedPrizeFcfa: 25000,
      areneCommissionBps: 2500,
      b2bPackageFcfa: 75000,
    },
    16,
  );
  assert.deepEqual(summary, {
    validatedCount: 16,
    totalEntryCollectedFcfa: 32000,
    entryCommissionFcfa: 8000,
    entryPrizeContributionFcfa: 24000,
    totalPrizePoolFcfa: 49000,
    b2bPackageFcfa: 75000,
    totalAreneRevenueFcfa: 83000,
  });
});

test("anti-triche vote gratuit : compte vérifié, pas participant, 1 vote par compte et par téléphone", () => {
  const match = { status: "OPEN" as const, creatorA: "c1", creatorB: "c8" };
  const accounts = new Set(["u1"]);
  const devices = new Set(["dev-1"]);

  assert.deepEqual(
    evaluateRecordedVote(match, { userId: "u2", deviceId: "dev-2", accountVerified: false }, accounts, devices),
    { accepted: false, reason: "NOT_VERIFIED" },
  );
  assert.deepEqual(
    evaluateRecordedVote(match, { userId: "c1", deviceId: "dev-2", accountVerified: true }, accounts, devices),
    { accepted: false, reason: "PARTICIPANT" },
  );
  assert.deepEqual(
    evaluateRecordedVote(match, { userId: "u1", deviceId: "dev-2", accountVerified: true }, accounts, devices),
    { accepted: false, reason: "ALREADY_VOTED" },
  );
  assert.deepEqual(
    evaluateRecordedVote(match, { userId: "u3", deviceId: "dev-1", accountVerified: true }, accounts, devices),
    { accepted: false, reason: "DEVICE_ALREADY_VOTED" },
  );
  assert.deepEqual(
    evaluateRecordedVote(match, { userId: "u4", deviceId: "dev-4", accountVerified: true }, accounts, devices),
    { accepted: true },
  );
});

test("progression automatique du vainqueur vers le tour suivant jusqu'à la finale", () => {
  assert.deepEqual(nextBracketSlot(8, 1, 1), { nextRound: 2, nextMatchOrder: 1, slot: "A" });
  assert.deepEqual(nextBracketSlot(8, 1, 2), { nextRound: 2, nextMatchOrder: 1, slot: "B" });
  assert.deepEqual(nextBracketSlot(8, 2, 2), { nextRound: 3, nextMatchOrder: 1, slot: "B" });
  assert.equal(nextBracketSlot(8, 3, 1), null);

  const outcome = resolveMatchOutcome({
    status: "OPEN",
    creatorA: "c1",
    creatorB: "c8",
    votesA: 120,
    votesB: 94,
  });
  assert.deepEqual(outcome, { winnerSide: "A", winnerUserId: "c1", loserUserId: "c8" });

  assert.throws(
    () =>
      resolveMatchOutcome({
        status: "OPEN",
        creatorA: "c1",
        creatorB: "c8",
        votesA: 50,
        votesB: 50,
      }),
    (err: unknown) => err instanceof RuleViolation && err.code === "MATCH_TIE",
  );
});
