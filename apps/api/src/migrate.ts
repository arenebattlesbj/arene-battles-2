import { loadConfig } from "./config.ts";
import { createPool, migrate } from "./db/database.ts";

const pool = createPool(loadConfig());
try {
  const applied = await migrate(pool);
  console.log(applied.length ? `Migrations appliquées : ${applied.join(", ")}` : "Base à jour.");
} finally {
  await pool.end();
}
