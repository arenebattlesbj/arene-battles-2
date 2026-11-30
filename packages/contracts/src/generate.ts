import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { enums, ephemeralEnvelope, events, officialEnvelope, type EventSpec, type FieldKind } from "./schema.ts";

/** Racine du dépôt (les chemins de sortie lui sont relatifs). */
export const repoRoot = join(dirname(fileURLToPath(import.meta.url)), "..", "..", "..");

export const outputs = {
  ts: "packages/contracts/src/events.generated.ts",
  dart: "apps/mobile/lib/contracts/events.g.dart",
} as const;

const banner = [
  "Généré par packages/contracts depuis src/schema.ts : ne pas modifier à la main.",
  "Pour régénérer : npm run contracts",
];

interface Entry {
  type: string;
  name: string;
  spec: EventSpec;
  fields: [string, FieldKind][];
}

export function pascal(snake: string): string {
  return snake
    .toLowerCase()
    .split("_")
    .map((word) => word.charAt(0).toUpperCase() + word.slice(1))
    .join("");
}

export function camel(snake: string): string {
  const name = pascal(snake);
  return name.charAt(0).toLowerCase() + name.slice(1);
}

function entries(): Entry[] {
  return Object.entries(events).map(([type, spec]) => {
    const envelope = spec.official ? officialEnvelope : ephemeralEnvelope;
    return {
      type,
      name: pascal(type),
      spec,
      fields: [...Object.entries(envelope), ...Object.entries(spec.fields)] as [string, FieldKind][],
    };
  });
}

/** Contenu attendu de chaque fichier généré, indexé par chemin relatif au dépôt. */
export function generateAll(): Map<string, string> {
  const list = entries();
  return new Map([
    [outputs.ts, typescript(list)],
    [outputs.dart, dart(list)],
  ]);
}

function typescript(list: Entry[]): string {
  const kind = (k: FieldKind): string =>
    typeof k === "object"
      ? k.enum
      : { int: "number", string: "string", bool: "boolean", timestamp: "string", "string[]": "readonly string[]" }[k];
  const union = (name: string, members: string[]) => [`export type ${name} =`, ...members.map((m) => `  | ${m}`)].join("\n") + ";";

  const out = [...banner.map((line) => `// ${line}`), ""];
  for (const [name, values] of Object.entries(enums)) {
    out.push(`export type ${name} = ${values.map((v) => JSON.stringify(v)).join(" | ")};`);
  }
  out.push("");
  for (const e of list) {
    out.push(`/** ${e.spec.description} */`, `export interface ${e.name} {`, `  readonly type: ${JSON.stringify(e.type)};`);
    for (const [field, k] of e.fields) out.push(`  readonly ${field}: ${kind(k)};`);
    out.push("}", "");
  }
  out.push(union("OfficialEvent", list.filter((e) => e.spec.official).map((e) => e.name)), "");
  out.push(union("EphemeralEvent", list.filter((e) => !e.spec.official).map((e) => e.name)), "");
  out.push("export type ArenaEvent = OfficialEvent | EphemeralEvent;", "");
  out.push('export type ArenaEventType = ArenaEvent["type"];', "");
  return out.join("\n");
}

function dart(list: Entry[]): string {
  const type = (k: FieldKind): string =>
    typeof k === "object"
      ? k.enum
      : { int: "int", string: "String", bool: "bool", timestamp: "DateTime", "string[]": "List<String>" }[k];
  const read = (field: string, k: FieldKind): string => {
    const raw = `json['${field}']`;
    if (typeof k === "object") return `${k.enum}.parse(${raw} as String)`;
    switch (k) {
      case "int":
        return `${raw} as int`;
      case "string":
        return `${raw} as String`;
      case "bool":
        return `${raw} as bool`;
      case "timestamp":
        return `DateTime.parse(${raw} as String)`;
      case "string[]":
        return `(${raw} as List<dynamic>).cast<String>()`;
    }
  };
  const inherited = (official: boolean) => (official ? ["battleId", "at", "seq"] : ["battleId", "at"]);

  const out = [...banner.map((line) => `// ${line}`), "", ""];
  for (const [name, values] of Object.entries(enums)) {
    out.push(`enum ${name} {`);
    values.forEach((v, i) => out.push(`  ${camel(v)}('${v}')${i === values.length - 1 ? ";" : ","}`));
    out.push(
      "",
      `  const ${name}(this.value);`,
      "",
      "  /// Valeur telle qu'elle circule en JSON.",
      "  final String value;",
      "",
      `  static ${name} parse(String value) => values.firstWhere(`,
      "        (e) => e.value == value,",
      "        orElse: () => throw FormatException('" + name + " inconnu : $value'),",
      "      );",
      "}",
      "",
    );
  }

  out.push(
    "/// Événement envoyé par le serveur. Les officiels portent un numéro `seq`.",
    "sealed class ArenaEvent {",
    "  const ArenaEvent({required this.battleId, required this.at});",
    "",
    "  final String battleId;",
    "",
    "  /// Heure de l'horloge du serveur.",
    "  final DateTime at;",
    "",
    "  String get type;",
    "",
    "  static ArenaEvent fromJson(Map<String, dynamic> json) => switch (json['type']) {",
    ...list.map((e) => `        '${e.type}' => ${e.name}.fromJson(json),`),
    "        final unknown => throw FormatException('Événement inconnu : $unknown'),",
    "      };",
    "}",
    "",
    "/// Événement officiel : numéroté et enregistré. Un trou dans les numéros impose une resynchronisation.",
    "sealed class OfficialEvent extends ArenaEvent {",
    "  const OfficialEvent({required super.battleId, required super.at, required this.seq});",
    "",
    "  final int seq;",
    "}",
    "",
    "/// Événement éphémère : sans numéro, jamais enregistré.",
    "sealed class EphemeralEvent extends ArenaEvent {",
    "  const EphemeralEvent({required super.battleId, required super.at});",
    "}",
    "",
  );

  for (const e of list) {
    const base = e.spec.official ? "OfficialEvent" : "EphemeralEvent";
    const own = e.fields.filter(([field]) => !inherited(e.spec.official).includes(field));
    const params = [...inherited(e.spec.official).map((f) => `required super.${f}`), ...own.map(([f]) => `required this.${f}`)];
    out.push(
      `/// ${e.spec.description}`,
      `final class ${e.name} extends ${base} {`,
      `  const ${e.name}({`,
      ...params.map((p) => `    ${p},`),
      "  });",
      "",
      `  factory ${e.name}.fromJson(Map<String, dynamic> json) => ${e.name}(`,
      ...e.fields.map(([f, k]) => `        ${f}: ${read(f, k)},`),
      "      );",
      "",
      "  @override",
      `  String get type => '${e.type}';`,
    );
    if (own.length > 0) out.push("");
    for (const [f, k] of own) out.push(`  final ${type(k)} ${f};`);
    out.push("}", "");
  }
  return out.join("\n");
}
