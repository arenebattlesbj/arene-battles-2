// Types minimaux du pilote PostgreSQL `pg` (le paquet @types/pg n'est pas installé).
declare module "pg" {
  export interface QueryResult<R> {
    rows: R[];
    rowCount: number | null;
  }

  export interface PoolConfig {
    connectionString?: string;
    /** Options de session PostgreSQL, ex. "-c search_path=mon_schema". */
    options?: string;
    max?: number;
  }

  export interface Queryable {
    query<R = Record<string, unknown>>(text: string, values?: readonly unknown[]): Promise<QueryResult<R>>;
  }

  export interface PoolClient extends Queryable {
    release(error?: Error | boolean): void;
  }

  export class Pool implements Queryable {
    constructor(config?: PoolConfig);
    query<R = Record<string, unknown>>(text: string, values?: readonly unknown[]): Promise<QueryResult<R>>;
    connect(): Promise<PoolClient>;
    end(): Promise<void>;
    on(event: "error", listener: (error: Error) => void): this;
  }

  /** Erreur renvoyée par PostgreSQL ; code 23505 = contrainte d'unicité violée. */
  export interface DatabaseError extends Error {
    code?: string;
    constraint?: string;
  }

  const pg: { Pool: typeof Pool };
  export default pg;
}
