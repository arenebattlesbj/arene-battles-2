import type { ArenaEvent } from "./events.generated.ts";
import { enums, ephemeralEnvelope, events, officialEnvelope, type FieldKind } from "./schema.ts";

/** Événement qui ne respecte pas le schéma. Le message est en français, pour les journaux. */
export class ContractError extends Error {
  override name = "ContractError";
}

const isoInstant = /^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(\.\d{1,9})?(Z|[+-]\d{2}:\d{2})$/;

/**
 * Vérifie qu'un objet reçu (JSON déjà décodé) est un événement valide et le renvoie typé.
 * Refuse : type inconnu, champ manquant ou en trop, mauvais type, entier décimal, valeur
 * d'énumération inconnue, date mal formée, seq absent ou inférieur à 1, seq sur un éphémère.
 */
export function parseEvent(input: unknown): ArenaEvent {
  if (typeof input !== "object" || input === null || Array.isArray(input)) {
    throw new ContractError("un événement doit être un objet JSON");
  }
  const record = input as Record<string, unknown>;
  const type = record.type;
  if (typeof type !== "string" || !Object.hasOwn(events, type)) {
    throw new ContractError(`type d'événement inconnu : ${String(type)}`);
  }
  const spec = events[type as keyof typeof events];
  if (!spec.official && "seq" in record) {
    throw new ContractError(`${type} est éphémère : il ne porte pas de seq`);
  }
  const fields: Record<string, FieldKind> = { ...(spec.official ? officialEnvelope : ephemeralEnvelope), ...spec.fields };
  for (const [name, kind] of Object.entries(fields)) {
    if (!(name in record)) throw new ContractError(`${type} : champ manquant « ${name} »`);
    check(type, name, kind, record[name]);
  }
  if (spec.official && (record.seq as number) < 1) {
    throw new ContractError(`${type} : seq commence à 1`);
  }
  const extra = Object.keys(record).filter((key) => key !== "type" && !(key in fields));
  if (extra.length > 0) throw new ContractError(`${type} : champ inconnu « ${extra.join(", ")} »`);
  return record as unknown as ArenaEvent;
}

function check(type: string, name: string, kind: FieldKind, value: unknown): void {
  const fail = (expected: string) => {
    throw new ContractError(`${type} : « ${name} » doit être ${expected}, reçu ${JSON.stringify(value)}`);
  };
  if (typeof kind === "object") {
    const allowed: readonly string[] = enums[kind.enum];
    if (typeof value !== "string" || !allowed.includes(value)) fail(`l'une des valeurs ${allowed.join(", ")}`);
    return;
  }
  switch (kind) {
    case "int":
      if (!Number.isSafeInteger(value)) fail("un entier");
      return;
    case "string":
      if (typeof value !== "string") fail("une chaîne");
      return;
    case "bool":
      if (typeof value !== "boolean") fail("un booléen");
      return;
    case "timestamp":
      if (typeof value !== "string" || !isoInstant.test(value) || Number.isNaN(Date.parse(value))) {
        fail("une date ISO 8601 avec fuseau (ex. 2026-10-28T20:00:00Z)");
      }
      return;
    case "string[]":
      if (!Array.isArray(value) || value.some((item) => typeof item !== "string")) fail("une liste de chaînes");
      return;
  }
}
