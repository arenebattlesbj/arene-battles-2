// Écrit les fichiers générés (TypeScript, Dart, C#) à partir de src/schema.ts.
// Avec --check : n'écrit rien et échoue si un fichier généré n'est plus à jour.
import { existsSync, mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { generateAll, repoRoot } from "../src/generate.ts";

const check = process.argv.includes("--check");
const stale: string[] = [];

for (const [path, content] of generateAll()) {
  const file = join(repoRoot, path);
  if (existsSync(file) && readFileSync(file, "utf8") === content) continue;
  if (check) {
    stale.push(path);
    continue;
  }
  mkdirSync(dirname(file), { recursive: true });
  writeFileSync(file, content);
  console.log(`écrit : ${path}`);
}

if (stale.length > 0) {
  console.error(`Fichiers générés périmés :\n  ${stale.join("\n  ")}\nLancer : pnpm --filter @arene/contracts generate`);
  process.exit(1);
}
