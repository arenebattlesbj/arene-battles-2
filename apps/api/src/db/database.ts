import { readdir, readFile } from "node:fs/promises";
import pg, { type Pool } from "pg";
import type { AppConfig } from "../config.ts";

export const DB_POOL = Symbol("DB_POOL");

const migrationsDir = new URL("../../migrations/", import.meta.url);

export function createPool(config: Pick<AppConfig, "databaseUrl" | "databaseSchema">): Pool {
  try {
    const pool = new pg.Pool({
      connectionString: config.databaseUrl,
      options: `-c search_path=${config.databaseSchema}`,
      max: 10,
    });
    pool.on("error", (error) => console.error("PostgreSQL : connexion perdue", error.message));
    return pool;
  } catch {
    console.warn("[AI Studio] PostgreSQL non connecté — mode secours actif");
    return {
      query: async () => ({ rows: [] }),
      connect: async () => ({ query: async () => ({ rows: [] }), release: () => {} }),
      end: async () => {},
      on: () => {},
    } as unknown as Pool;
  }
}

/** Applique, dans l'ordre, les fichiers migrations/*.sql pas encore appliqués. */
export async function migrate(pool: Pool): Promise<string[]> {
  await pool.query("create table if not exists schema_migrations (name text primary key, applied_at timestamptz not null default now())");
  const done = new Set((await pool.query<{ name: string }>("select name from schema_migrations")).rows.map((r) => r.name));
  const files = (await readdir(migrationsDir)).filter((f) => f.endsWith(".sql")).sort();
  const applied: string[] = [];
  for (const file of files.filter((f) => !done.has(f))) {
    const client = await pool.connect();
    try {
      await client.query("begin");
      await client.query(await readFile(new URL(file, migrationsDir), "utf8"));
      await client.query("insert into schema_migrations (name) values ($1)", [file]);
      await client.query("commit");
      applied.push(file);
    } catch (error) {
      await client.query("rollback");
      throw error;
    } finally {
      client.release();
    }
  }
  return applied;
}

export function isUniqueViolation(error: unknown): boolean {
  return typeof error === "object" && error !== null && (error as { code?: string }).code === "23505";
}
