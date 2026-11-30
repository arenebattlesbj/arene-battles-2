import type { OfficialEvent, Side } from "@arene/contracts";
import { Inject, Injectable } from "@nestjs/common";
import type { Pool, PoolClient } from "pg";
import { DB_POOL } from "../db/database.ts";
import type { Voter } from "./battle.ts";

export interface NewBattle {
  id: string;
  creators: Record<Side, string>;
  jurors: string[];
  finalTierMinSupporters: number;
  status: string;
}

/** Accès PostgreSQL des batailles. Le moteur décide ; ce dépôt garde la trace, avec les contraintes en base. */
@Injectable()
export class BattleRepository {
  private readonly pool: Pool;

  constructor(@Inject(DB_POOL) pool: Pool) {
    this.pool = pool;
  }

  async createBattle(battle: NewBattle): Promise<void> {
    await this.pool.query(
      "insert into battles (id, creator_a, creator_b, jurors, final_tier_min_supporters, status) values ($1, $2, $3, $4, $5, $6)",
      [battle.id, battle.creators.A, battle.creators.B, battle.jurors, battle.finalTierMinSupporters, battle.status],
    );
  }

  /**
   * Enregistre des événements officiels et leurs effets, dans une seule transaction : statut de la
   * bataille, votes et notes effacés quand une manche est rejouée (D-019).
   */
  async appendEvents(battleId: string, events: readonly OfficialEvent[]): Promise<void> {
    if (events.length === 0) return;
    await this.transaction(async (client) => {
      for (const event of events) {
        await client.query("insert into battle_events (battle_id, seq, type, event, at) values ($1, $2, $3, $4, $5)", [
          battleId,
          event.seq,
          event.type,
          JSON.stringify(event),
          event.at,
        ]);
        if (event.type === "BATTLE_STATUS_CHANGED") {
          await client.query("update battles set status = $2 where id = $1", [battleId, event.status]);
        } else if (event.type === "ROUND_REPLAYED") {
          await client.query("delete from votes where battle_id = $1 and round = $2", [battleId, event.round]);
          await client.query("delete from jury_scores where battle_id = $1 and round = $2", [battleId, event.round]);
        }
      }
    });
  }

  /** Lève une erreur PostgreSQL 23505 si le compte ou le téléphone a déjà voté dans cette manche. */
  async insertVote(battleId: string, round: number, voter: Voter, side: Side, castAt: Date): Promise<void> {
    await this.pool.query("insert into votes (battle_id, round, user_id, device_id, side, cast_at) values ($1, $2, $3, $4, $5, $6)", [
      battleId,
      round,
      voter.userId,
      voter.deviceId,
      side,
      castAt.toISOString(),
    ]);
  }

  async saveJuryScore(battleId: string, round: number, jurorId: string, scoreA: number, scoreB: number, at: Date): Promise<void> {
    await this.pool.query(
      `insert into jury_scores (battle_id, round, juror_id, score_a, score_b, updated_at) values ($1, $2, $3, $4, $5, $6)
       on conflict (battle_id, round, juror_id) do update set score_a = excluded.score_a, score_b = excluded.score_b, updated_at = excluded.updated_at`,
      [battleId, round, jurorId, scoreA, scoreB, at.toISOString()],
    );
  }

  async battleExists(battleId: string): Promise<boolean> {
    const result = await this.pool.query("select 1 from battles where id = $1", [battleId]);
    return result.rows.length > 0;
  }

  /** Événements officiels enregistrés après seq, pour la resynchronisation. */
  async eventsAfter(battleId: string, seq: number): Promise<OfficialEvent[]> {
    const result = await this.pool.query<{ event: OfficialEvent }>(
      "select event from battle_events where battle_id = $1 and seq > $2 order by seq",
      [battleId, seq],
    );
    return result.rows.map((row) => row.event);
  }

  private async transaction(work: (client: PoolClient) => Promise<void>): Promise<void> {
    const client = await this.pool.connect();
    try {
      await client.query("begin");
      await work(client);
      await client.query("commit");
    } catch (error) {
      await client.query("rollback");
      throw error;
    } finally {
      client.release();
    }
  }
}
