import type { Side } from "@arene/contracts";
import { Inject, Injectable } from "@nestjs/common";
import type { Pool, PoolClient } from "pg";
import { DB_POOL } from "../db/database.ts";
import type {
  BracketMatch,
  EntryStatus,
  MatchMode,
  MatchStatus,
  OrganizerType,
  SlotsCount,
  StageName,
  TournamentStatus,
} from "./tournament.ts";

export interface TournamentRow {
  id: string;
  title: string;
  category: string;
  organizerName: string;
  organizerType: OrganizerType;
  slotsCount: SlotsCount;
  entryFeeFcfa: number;
  guaranteedPrizeFcfa: number;
  areneCommissionBps: number;
  b2bPackageFcfa: number;
  status: TournamentStatus;
  currentRound: number;
  winnerUserId: string | null;
  startsAt: string | null;
  endedAt: string | null;
  createdAt: string;
}

export interface TournamentEntryRow {
  id: string;
  tournamentId: string;
  userId: string;
  displayName: string;
  videoUrl: string | null;
  seed: number | null;
  entryStatus: EntryStatus;
  entryPaymentId: string | null;
  createdAt: string;
}

export interface TournamentMatchRow extends BracketMatch {
  id: string;
  tournamentId: string;
  battleId: string | null;
  voteClosesAt: string | null;
  revealedAt: string | null;
}

export interface CreateTournamentInput {
  title: string;
  category: string;
  organizerName: string;
  organizerType: OrganizerType;
  slotsCount: SlotsCount;
  entryFeeFcfa: number;
  guaranteedPrizeFcfa: number;
  areneCommissionBps: number;
  b2bPackageFcfa: number;
  startsAt: string | null;
}

@Injectable()
export class TournamentRepository {
  private readonly pool: Pool;

  constructor(@Inject(DB_POOL) pool: Pool) {
    this.pool = pool;
  }

  async createTournament(input: CreateTournamentInput): Promise<TournamentRow> {
    const result = await this.pool.query<Record<string, unknown>>(
      `insert into tournaments (
        title, category, organizer_name, organizer_type, slots_count,
        entry_fee_fcfa, guaranteed_prize_fcfa, arene_commission_bps, b2b_package_fcfa,
        status, starts_at
      ) values ($1, $2, $3, $4, $5, $6, $7, $8, $9, 'REGISTRATION', $10)
      returning *`,
      [
        input.title,
        input.category,
        input.organizerName,
        input.organizerType,
        input.slotsCount,
        input.entryFeeFcfa,
        input.guaranteedPrizeFcfa,
        input.areneCommissionBps,
        input.b2bPackageFcfa,
        input.startsAt,
      ],
    );
    return mapTournamentRow(result.rows[0]!);
  }

  async listTournaments(): Promise<TournamentRow[]> {
    const result = await this.pool.query<Record<string, unknown>>(
      "select * from tournaments order by created_at desc limit 50",
    );
    return result.rows.map(mapTournamentRow);
  }

  async findTournament(id: string): Promise<TournamentRow | null> {
    const result = await this.pool.query<Record<string, unknown>>(
      "select * from tournaments where id = $1",
      [id],
    );
    return result.rows[0] ? mapTournamentRow(result.rows[0]) : null;
  }

  async listEntries(tournamentId: string): Promise<TournamentEntryRow[]> {
    const result = await this.pool.query<Record<string, unknown>>(
      "select * from tournament_entries where tournament_id = $1 order by coalesce(seed, 9999), created_at asc",
      [tournamentId],
    );
    return result.rows.map(mapEntryRow);
  }

  async listMatches(tournamentId: string): Promise<TournamentMatchRow[]> {
    const result = await this.pool.query<Record<string, unknown>>(
      "select * from tournament_matches where tournament_id = $1 order by round_number asc, match_order asc",
      [tournamentId],
    );
    return result.rows.map(mapMatchRow);
  }

  async findMatch(tournamentId: string, matchId: string): Promise<TournamentMatchRow | null> {
    const result = await this.pool.query<Record<string, unknown>>(
      "select * from tournament_matches where tournament_id = $1 and id = $2",
      [tournamentId, matchId],
    );
    return result.rows[0] ? mapMatchRow(result.rows[0]) : null;
  }

  async upsertEntry(input: {
    tournamentId: string;
    userId: string;
    displayName: string;
    videoUrl: string | null;
    entryStatus: EntryStatus;
  }): Promise<TournamentEntryRow> {
    const result = await this.pool.query<Record<string, unknown>>(
      `insert into tournament_entries (tournament_id, user_id, display_name, video_url, entry_status)
       values ($1, $2, $3, $4, $5)
       on conflict (tournament_id, user_id) do update
         set display_name = excluded.display_name,
             video_url = coalesce(excluded.video_url, tournament_entries.video_url)
       returning *`,
      [input.tournamentId, input.userId, input.displayName, input.videoUrl, input.entryStatus],
    );
    return mapEntryRow(result.rows[0]!);
  }

  async validateEntry(tournamentId: string, entryId: string, seed: number | null): Promise<TournamentEntryRow | null> {
    const result = await this.pool.query<Record<string, unknown>>(
      `update tournament_entries
       set entry_status = 'VALIDATED',
           seed = coalesce($3, seed)
       where tournament_id = $1 and id = $2
       returning *`,
      [tournamentId, entryId, seed],
    );
    return result.rows[0] ? mapEntryRow(result.rows[0]) : null;
  }

  async persistBracketLaunch(
    tournamentId: string,
    seededEntries: ReadonlyArray<{ id: string; seed: number }>,
    matches: readonly BracketMatch[],
    voteClosesAt: Date,
  ): Promise<void> {
    await this.transaction(async (client) => {
      for (const entry of seededEntries) {
        await client.query(
          "update tournament_entries set seed = $2 where id = $1 and tournament_id = $3",
          [entry.id, entry.seed, tournamentId],
        );
      }

      for (const match of matches) {
        await client.query(
          `insert into tournament_matches (
            tournament_id, round_number, match_order, stage_name, mode,
            creator_a, creator_b, video_a_url, video_b_url, status, vote_closes_at
          ) values ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11)`,
          [
            tournamentId,
            match.roundNumber,
            match.matchOrder,
            match.stageName,
            match.mode,
            match.creatorA,
            match.creatorB,
            match.videoAUrl,
            match.videoBUrl,
            match.status,
            match.status === "OPEN" ? voteClosesAt.toISOString() : null,
          ],
        );
      }

      await client.query(
        "update tournaments set status = 'LIVE', current_round = 1 where id = $1",
        [tournamentId],
      );
    });
  }

  async insertRecordedVote(
    matchId: string,
    userId: string,
    deviceId: string,
    side: Side,
    castAt: Date,
  ): Promise<{ votesA: number; votesB: number }> {
    let counts = { votesA: 0, votesB: 0 };
    await this.transaction(async (client) => {
      await client.query(
        "insert into tournament_match_votes (match_id, user_id, device_id, side, cast_at) values ($1, $2, $3, $4, $5)",
        [matchId, userId, deviceId, side, castAt.toISOString()],
      );
      const updated = await client.query<{ votes_a: number; votes_b: number }>(
        `update tournament_matches
         set votes_a = votes_a + $2,
             votes_b = votes_b + $3
         where id = $1
         returning votes_a, votes_b`,
        [matchId, side === "A" ? 1 : 0, side === "B" ? 1 : 0],
      );
      counts = {
        votesA: Number(updated.rows[0]?.votes_a ?? 0),
        votesB: Number(updated.rows[0]?.votes_b ?? 0),
      };
    });
    return counts;
  }

  async applyMatchReveal(input: {
    tournamentId: string;
    matchId: string;
    winnerSide: Side;
    winnerUserId: string;
    loserUserId: string;
    winnerVideoUrl: string | null;
    revealedAt: Date;
    nextSlot: { nextRound: number; nextMatchOrder: number; slot: Side } | null;
    nextVoteClosesAt: Date;
  }): Promise<void> {
    await this.transaction(async (client) => {
      await client.query(
        `update tournament_matches
         set status = 'REVEALED',
             winner_side = $2,
             winner_user_id = $3,
             revealed_at = $4
         where id = $1`,
        [input.matchId, input.winnerSide, input.winnerUserId, input.revealedAt.toISOString()],
      );

      await client.query(
        `update tournament_entries
         set entry_status = 'ELIMINATED'
         where tournament_id = $1 and user_id = $2`,
        [input.tournamentId, input.loserUserId],
      );

      if (input.nextSlot) {
        const colCreator = input.nextSlot.slot === "A" ? "creator_a" : "creator_b";
        const colVideo = input.nextSlot.slot === "A" ? "video_a_url" : "video_b_url";
        const updatedNext = await client.query<{ creator_a: string | null; creator_b: string | null }>(
          `update tournament_matches
           set ${colCreator} = $4,
               ${colVideo} = $5
           where tournament_id = $1 and round_number = $2 and match_order = $3
           returning creator_a, creator_b`,
          [
            input.tournamentId,
            input.nextSlot.nextRound,
            input.nextSlot.nextMatchOrder,
            input.winnerUserId,
            input.winnerVideoUrl,
          ],
        );

        const nextRow = updatedNext.rows[0];
        if (nextRow?.creator_a && nextRow?.creator_b) {
          await client.query(
            `update tournament_matches
             set status = 'OPEN',
                 vote_closes_at = $4
             where tournament_id = $1 and round_number = $2 and match_order = $3 and status = 'PENDING'`,
            [
              input.tournamentId,
              input.nextSlot.nextRound,
              input.nextSlot.nextMatchOrder,
              input.nextVoteClosesAt.toISOString(),
            ],
          );
          await client.query(
            "update tournaments set current_round = greatest(current_round, $2) where id = $1",
            [input.tournamentId, input.nextSlot.nextRound],
          );
        }
      } else {
        await client.query(
          `update tournament_entries
           set entry_status = 'CHAMPION'
           where tournament_id = $1 and user_id = $2`,
          [input.tournamentId, input.winnerUserId],
        );
        await client.query(
          `update tournaments
           set status = 'ENDED',
               winner_user_id = $2,
               ended_at = $3
           where id = $1`,
          [input.tournamentId, input.winnerUserId, input.revealedAt.toISOString()],
        );
      }
    });
  }

  async attachLiveBattle(matchId: string, battleId: string): Promise<void> {
    await this.pool.query(
      "update tournament_matches set battle_id = $2, mode = 'LIVE' where id = $1",
      [matchId, battleId],
    );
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

function mapTournamentRow(row: Record<string, unknown>): TournamentRow {
  return {
    id: String(row.id),
    title: String(row.title),
    category: String(row.category),
    organizerName: String(row.organizer_name),
    organizerType: row.organizer_type as OrganizerType,
    slotsCount: Number(row.slots_count) as SlotsCount,
    entryFeeFcfa: Number(row.entry_fee_fcfa),
    guaranteedPrizeFcfa: Number(row.guaranteed_prize_fcfa),
    areneCommissionBps: Number(row.arene_commission_bps),
    b2bPackageFcfa: Number(row.b2b_package_fcfa),
    status: row.status as TournamentStatus,
    currentRound: Number(row.current_round),
    winnerUserId: row.winner_user_id ? String(row.winner_user_id) : null,
    startsAt: row.starts_at ? String(row.starts_at) : null,
    endedAt: row.ended_at ? String(row.ended_at) : null,
    createdAt: String(row.created_at),
  };
}

function mapEntryRow(row: Record<string, unknown>): TournamentEntryRow {
  return {
    id: String(row.id),
    tournamentId: String(row.tournament_id),
    userId: String(row.user_id),
    displayName: String(row.display_name),
    videoUrl: row.video_url ? String(row.video_url) : null,
    seed: row.seed !== null && row.seed !== undefined ? Number(row.seed) : null,
    entryStatus: row.entry_status as EntryStatus,
    entryPaymentId: row.entry_payment_id ? String(row.entry_payment_id) : null,
    createdAt: String(row.created_at),
  };
}

function mapMatchRow(row: Record<string, unknown>): TournamentMatchRow {
  return {
    id: String(row.id),
    tournamentId: String(row.tournament_id),
    roundNumber: Number(row.round_number),
    matchOrder: Number(row.match_order),
    stageName: row.stage_name as StageName,
    mode: row.mode as MatchMode,
    creatorA: row.creator_a ? String(row.creator_a) : null,
    creatorB: row.creator_b ? String(row.creator_b) : null,
    videoAUrl: row.video_a_url ? String(row.video_a_url) : null,
    videoBUrl: row.video_b_url ? String(row.video_b_url) : null,
    battleId: row.battle_id ? String(row.battle_id) : null,
    votesA: Number(row.votes_a ?? 0),
    votesB: Number(row.votes_b ?? 0),
    winnerSide: row.winner_side ? (String(row.winner_side) as Side) : null,
    winnerUserId: row.winner_user_id ? String(row.winner_user_id) : null,
    status: row.status as MatchStatus,
    voteClosesAt: row.vote_closes_at ? String(row.vote_closes_at) : null,
    revealedAt: row.revealed_at ? String(row.revealed_at) : null,
  };
}
