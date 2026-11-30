import assert from "node:assert/strict";
import { test } from "node:test";
import { roundResult, shareA } from "./scoring.ts";

test("la part de A est un entier sur 10 000 ; sans voix, 5 000", () => {
  assert.equal(shareA(0, 0), 5000);
  assert.equal(shareA(1, 3), 2500);
  assert.equal(shareA(2, 1), 6667);
});

test("score de manche = 50 % public + 50 % jury (manche 1 du simulateur : Bio gagne)", () => {
  const result = roundResult({ votesA: 46, votesB: 54, juryA: 22, juryB: 25, publicOnly: false });
  assert.equal(result.winner, "B");
  assert.equal(result.publicShareA, 4600);
  assert.equal(result.juryShareA, 4681);
  assert.equal(result.scoreA + result.scoreB, 10000);
  assert.ok(result.scoreB > result.scoreA);
});

test("l'arrondi ne contredit jamais le vainqueur", () => {
  // A gagne d'une voix sur 20 001 : la part arrondie vaut 5 000, mais A doit afficher plus que B.
  const result = roundResult({ votesA: 10001, votesB: 10000, juryA: 10, juryB: 10, publicOnly: false });
  assert.equal(result.winner, "A");
  assert.equal(result.scoreA, 5001);
  assert.equal(result.scoreB, 4999);
});

test("score égal : la manche revient au plus de voix du public", () => {
  // Public 60 / 40, jury 4 / 6 : exactement 50 / 50 au score.
  const result = roundResult({ votesA: 60, votesB: 40, juryA: 4, juryB: 6, publicOnly: false });
  assert.equal(result.winner, "A");
  assert.ok(result.scoreA > 5000);
});

test("égalité parfaite (voix et jury) : manche nulle, 5 000 partout", () => {
  const result = roundResult({ votesA: 50, votesB: 50, juryA: 24, juryB: 24, publicOnly: false });
  assert.equal(result.winner, null);
  assert.equal(result.scoreA, 5000);
  assert.equal(result.scoreB, 5000);
});

test("manche décisive : le vote du public seul, le jury est ignoré", () => {
  const result = roundResult({ votesA: 30, votesB: 70, juryA: 30, juryB: 0, publicOnly: true });
  assert.equal(result.winner, "B");
  assert.equal(result.scoreA, 3000);
  assert.equal(result.juryShareA, 5000);
});

test("sans jury, une égalité des voix laisse la manche nulle (D-019)", () => {
  const result = roundResult({ votesA: 50, votesB: 50, juryA: 0, juryB: 0, publicOnly: true });
  assert.equal(result.winner, null);
  assert.equal(result.scoreA, 5000);
  assert.equal(result.scoreB, 5000);
});
