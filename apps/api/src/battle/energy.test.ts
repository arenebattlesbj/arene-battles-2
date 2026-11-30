import assert from "node:assert/strict";
import { test } from "node:test";
import { EnergyGauge } from "./energy.ts";
import { RuleViolation } from "./errors.ts";

test("chaque palier (25, 50, 75 %) n'est annoncé qu'une fois", () => {
  const gauge = new EnergyGauge(1);
  assert.deepEqual(gauge.add("aicha", 2600), [2500]);
  assert.deepEqual(gauge.add("aicha", 100), []);
  assert.deepEqual(gauge.add("aicha", 5000), [5000, 7500]);
});

test("le palier 100 % attend la foule, même face à un gros cadeau (D-012)", () => {
  const gauge = new EnergyGauge(3);
  assert.deepEqual(gauge.add("aicha", 20000), [2500, 5000, 7500]);
  assert.equal(gauge.value, 9999);
  assert.deepEqual(gauge.add("koffi", 2), []);
  assert.deepEqual(gauge.add("tchabi", 2), [10000]);
  assert.equal(gauge.value, 10000);
});

test("l'énergie totale produite n'a pas de plafond (Coupe des supporters)", () => {
  const gauge = new EnergyGauge(1);
  gauge.add("aicha", 20000);
  gauge.add("koffi", 500);
  assert.equal(gauge.value, 10000);
  assert.equal(gauge.total, 20500);
  assert.equal(gauge.supporters, 2);
});

test("une énergie nulle, négative ou décimale est refusée", () => {
  const gauge = new EnergyGauge(1);
  for (const amount of [0, -5, 1.5]) assert.throws(() => gauge.add("x", amount), RuleViolation);
});
