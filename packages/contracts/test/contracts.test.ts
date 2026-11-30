import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { join } from "node:path";
import { test } from "node:test";
import { generateAll, repoRoot } from "../src/generate.ts";
import { enums, ephemeralEnvelope, events, officialEnvelope, type EventTypeName, type FieldKind } from "../src/schema.ts";
import { ContractError, parseEvent } from "../src/validate.ts";

const at = "2026-10-28T20:00:00.000Z";

/** Un événement valide, rempli à partir du schéma. */
function sample(type: EventTypeName): Record<string, unknown> {
  const spec = events[type];
  const fields: Record<string, FieldKind> = { ...(spec.official ? officialEnvelope : ephemeralEnvelope), ...spec.fields };
  const event: Record<string, unknown> = { type };
  for (const [name, kind] of Object.entries(fields)) {
    if (typeof kind === "object") event[name] = enums[kind.enum][0];
    else event[name] = { int: 1, string: "b-1", bool: true, timestamp: at, "string[]": ["danse", "chant"] }[kind];
  }
  return event;
}

const types = Object.keys(events) as EventTypeName[];

test("les fichiers générés (TypeScript, Dart) sont à jour", () => {
  for (const [path, expected] of generateAll()) {
    assert.equal(readFileSync(join(repoRoot, path), "utf8"), expected, `${path} est périmé : npm run contracts`);
  }
});

test("chaque type d'événement valide passe le vérificateur", () => {
  for (const type of types) assert.equal(parseEvent(sample(type)).type, type);
});

test("un type inconnu est refusé", () => {
  assert.throws(() => parseEvent({ ...sample("VOTE_CLOSED"), type: "VOTE_COUNT" }), ContractError);
});

test("un champ manquant est refusé", () => {
  const event = sample("ROUND_STARTED");
  delete event.weight;
  assert.throws(() => parseEvent(event), /champ manquant « weight »/);
});

test("un champ inconnu est refusé", () => {
  assert.throws(() => parseEvent({ ...sample("VOTE_CLOSED"), votesA: 12 }), /champ inconnu/);
});

test("une valeur d'énumération inconnue est refusée", () => {
  assert.throws(() => parseEvent({ ...sample("PERFORMANCE_STARTED"), side: "C" }), /side/);
});

test("les scores sont des entiers : un score décimal est refusé", () => {
  assert.throws(() => parseEvent({ ...sample("ROUND_REVEALED"), scoreA: 5000.5 }), /scoreA/);
});

test("une date sans fuseau horaire est refusée", () => {
  assert.throws(() => parseEvent({ ...sample("VOTE_OPENED"), closesAt: "2026-10-28 20:01" }), /closesAt/);
});

test("un événement officiel est numéroté à partir de 1", () => {
  assert.throws(() => parseEvent({ ...sample("ROUND_STARTED"), seq: 0 }), /seq commence à 1/);
  const missing = sample("ROUND_STARTED");
  delete missing.seq;
  assert.throws(() => parseEvent(missing), /champ manquant « seq »/);
});

test("un événement éphémère ne porte jamais de seq", () => {
  for (const type of types.filter((t) => !events[t].official)) {
    assert.throws(() => parseEvent({ ...sample(type), seq: 3 }), /éphémère/);
  }
});

test("le décompte des votes n'est jamais diffusé en direct (D-010)", () => {
  for (const [type, spec] of Object.entries(events)) {
    for (const field of Object.keys(spec.fields)) {
      if (field === "juryCounted") continue; // N'indique pas le décompte des votes.
      assert.doesNotMatch(field, /vote|tally|count/i, `${type}.${field} exposerait le décompte des votes`);
    }
  }
});

test("seuls l'énergie et l'audience sont éphémères", () => {
  assert.deepEqual(types.filter((t) => !events[t].official).sort(), ["AUDIENCE_COUNT", "ENERGY_TICK"]);
});
