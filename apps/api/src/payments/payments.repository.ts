import { Inject, Injectable } from "@nestjs/common";
import type { Pool, PoolClient } from "pg";
import { DB_POOL } from "../db/database.ts";
import type { PaymentProvider, PaymentPurpose, PaymentStatus } from "./payments.ts";

export interface PaymentRow {
  id: string;
  idempotencyKey: string;
  provider: PaymentProvider;
  providerTxId: string | null;
  purpose: PaymentPurpose;
  userId: string;
  tournamentId: string | null;
  amountFcfa: number;
  providerFeeFcfa: number;
  areneRevenueFcfa: number;
  prizePoolFcfa: number;
  phoneNumber: string;
  status: PaymentStatus;
  checkoutUrl: string | null;
  metadata: Record<string, unknown>;
  createdAt: string;
  confirmedAt: string | null;
}

export interface WalletLedgerRow {
  id: number;
  userId: string;
  entryType: string;
  amountCredits: number;
  referenceId: string;
  battleId: string | null;
  tournamentId: string | null;
  createdAt: string;
}

export interface RevenueSummary {
  totalConfirmedFcfa: number;
  topupsFcfa: number;
  tournamentEntriesFcfa: number;
  b2bPackagesFcfa: number;
  areneRevenueFcfa: number;
  prizePoolTotalFcfa: number;
  confirmedPaymentsCount: number;
}

@Injectable()
export class PaymentsRepository {
  private readonly pool: Pool;

  constructor(@Inject(DB_POOL) pool: Pool) {
    this.pool = pool;
  }

  async findByIdempotencyKey(key: string): Promise<PaymentRow | null> {
    const result = await this.pool.query<Record<string, unknown>>(
      "select * from mobile_money_payments where idempotency_key = $1",
      [key],
    );
    return result.rows[0] ? mapPaymentRow(result.rows[0]) : null;
  }

  async findById(id: string): Promise<PaymentRow | null> {
    const result = await this.pool.query<Record<string, unknown>>(
      "select * from mobile_money_payments where id = $1",
      [id],
    );
    return result.rows[0] ? mapPaymentRow(result.rows[0]) : null;
  }

  async findByProviderTxId(providerTxId: string): Promise<PaymentRow | null> {
    const result = await this.pool.query<Record<string, unknown>>(
      "select * from mobile_money_payments where provider_tx_id = $1",
      [providerTxId],
    );
    return result.rows[0] ? mapPaymentRow(result.rows[0]) : null;
  }

  async createPayment(input: {
    idempotencyKey: string;
    provider: PaymentProvider;
    providerTxId: string | null;
    purpose: PaymentPurpose;
    userId: string;
    tournamentId: string | null;
    amountFcfa: number;
    areneRevenueFcfa: number;
    prizePoolFcfa: number;
    phoneNumber: string;
    checkoutUrl: string | null;
    metadata: Record<string, unknown>;
  }): Promise<PaymentRow> {
    const result = await this.pool.query<Record<string, unknown>>(
      `insert into mobile_money_payments (
        idempotency_key, provider, provider_tx_id, purpose, user_id, tournament_id,
        amount_fcfa, arene_revenue_fcfa, prize_pool_fcfa, phone_number,
        status, checkout_url, metadata
      ) values ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, 'PENDING', $11, $12::jsonb)
      returning *`,
      [
        input.idempotencyKey,
        input.provider,
        input.providerTxId,
        input.purpose,
        input.userId,
        input.tournamentId,
        input.amountFcfa,
        input.areneRevenueFcfa,
        input.prizePoolFcfa,
        input.phoneNumber,
        input.checkoutUrl,
        JSON.stringify(input.metadata),
      ],
    );
    return mapPaymentRow(result.rows[0]!);
  }

  /**
   * Confirme un paiement de manière strictement idempotente (verrou SQL `FOR UPDATE` + clé d'idempotence
   * dans le journal `wallet_ledger`). Crédite le portefeuille ou marque l'inscription tournoi payée.
   */
  async confirmPaymentIdempotent(
    paymentId: string,
    providerTxId: string | null,
    confirmedAt: Date,
  ): Promise<{ payment: PaymentRow; alreadyConfirmed: boolean }> {
    let outcome: { payment: PaymentRow; alreadyConfirmed: boolean } | null = null;
    await this.transaction(async (client) => {
      const lockRes = await client.query<Record<string, unknown>>(
        "select * from mobile_money_payments where id = $1 for update",
        [paymentId],
      );
      const row = lockRes.rows[0];
      if (!row) throw new Error(`PAYMENT_NOT_FOUND:${paymentId}`);

      const current = mapPaymentRow(row);
      if (current.status === "SUCCEEDED") {
        outcome = { payment: current, alreadyConfirmed: true };
        return;
      }

      const updatedRes = await client.query<Record<string, unknown>>(
        `update mobile_money_payments
         set status = 'SUCCEEDED',
             provider_tx_id = coalesce($2, provider_tx_id),
             confirmed_at = $3
         where id = $1
         returning *`,
        [paymentId, providerTxId, confirmedAt.toISOString()],
      );
      const confirmed = mapPaymentRow(updatedRes.rows[0]!);

      if (confirmed.purpose === "WALLET_TOPUP") {
        await client.query(
          `insert into wallet_ledger (
            user_id, entry_type, amount_credits, reference_id, idempotency_key
          ) values ($1, 'TOPUP', $2, $3, $4)
          on conflict (idempotency_key) do nothing`,
          [confirmed.userId, confirmed.amountFcfa, confirmed.id, `topup:${confirmed.id}`],
        );
      } else if (confirmed.purpose === "TOURNAMENT_ENTRY" && confirmed.tournamentId) {
        await client.query(
          `update tournament_entries
           set entry_status = case when entry_status = 'PENDING' then 'PAID' else entry_status end,
               entry_payment_id = $3
           where tournament_id = $1 and user_id = $2`,
          [confirmed.tournamentId, confirmed.userId, confirmed.id],
        );
      }

      outcome = { payment: confirmed, alreadyConfirmed: false };
    });

    return outcome!;
  }

  async getWalletBalance(userId: string): Promise<number> {
    const result = await this.pool.query<{ balance: string | number }>(
      "select coalesce(sum(amount_credits), 0) as balance from wallet_ledger where user_id = $1",
      [userId],
    );
    return Number(result.rows[0]?.balance ?? 0);
  }

  async getSpentTodayFcfa(userId: string, dayStart: Date): Promise<number> {
    const result = await this.pool.query<{ spent: string | number }>(
      `select coalesce(sum(-amount_credits), 0) as spent
       from wallet_ledger
       where user_id = $1 and entry_type = 'GIFT_SENT' and created_at >= $2`,
      [userId, dayStart.toISOString()],
    );
    return Number(result.rows[0]?.spent ?? 0);
  }

  async listWalletHistory(userId: string): Promise<WalletLedgerRow[]> {
    const result = await this.pool.query<Record<string, unknown>>(
      "select * from wallet_ledger where user_id = $1 order by created_at desc limit 50",
      [userId],
    );
    return result.rows.map(mapLedgerRow);
  }

  /**
   * Débite l'expéditeur et crédite le créateur destinataire dans une même transaction atomique,
   * après vérification du solde et du plafond journalier.
   */
  async recordGiftTransfer(input: {
    idempotencyKey: string;
    senderUserId: string;
    recipientUserId: string;
    battleId: string;
    priceFcfa: number;
    creatorShareFcfa: number;
    dayStart: Date;
    dailyCapFcfa: number;
  }): Promise<{ newBalance: number; duplicate: boolean }> {
    let result = { newBalance: 0, duplicate: false };

    await this.transaction(async (client) => {
      // Verrou consultatif par utilisateur pour sérialiser ses débits simultanés.
      await client.query("select pg_advisory_xact_lock(hashtext($1))", [input.senderUserId]);

      const dup = await client.query<{ id: number }>(
        "select id from wallet_ledger where idempotency_key = $1",
        [`gift-debit:${input.idempotencyKey}`],
      );
      if (dup.rows.length > 0) {
        const bal = await client.query<{ balance: string | number }>(
          "select coalesce(sum(amount_credits), 0) as balance from wallet_ledger where user_id = $1",
          [input.senderUserId],
        );
        result = { newBalance: Number(bal.rows[0]?.balance ?? 0), duplicate: true };
        return;
      }

      const balRes = await client.query<{ balance: string | number }>(
        "select coalesce(sum(amount_credits), 0) as balance from wallet_ledger where user_id = $1",
        [input.senderUserId],
      );
      const balance = Number(balRes.rows[0]?.balance ?? 0);
      if (balance < input.priceFcfa) {
        throw new Error(`INSUFFICIENT_BALANCE:${balance}`);
      }

      const spentRes = await client.query<{ spent: string | number }>(
        `select coalesce(sum(-amount_credits), 0) as spent
         from wallet_ledger
         where user_id = $1 and entry_type = 'GIFT_SENT' and created_at >= $2`,
        [input.senderUserId, input.dayStart.toISOString()],
      );
      const spentToday = Number(spentRes.rows[0]?.spent ?? 0);
      if (spentToday + input.priceFcfa > input.dailyCapFcfa) {
        throw new Error("DAILY_LIMIT_REACHED");
      }

      await client.query(
        `insert into wallet_ledger (user_id, entry_type, amount_credits, reference_id, idempotency_key, battle_id)
         values ($1, 'GIFT_SENT', $2, $3, $4, $5)`,
        [
          input.senderUserId,
          -input.priceFcfa,
          input.idempotencyKey,
          `gift-debit:${input.idempotencyKey}`,
          input.battleId,
        ],
      );

      if (input.creatorShareFcfa > 0) {
        await client.query(
          `insert into wallet_ledger (user_id, entry_type, amount_credits, reference_id, idempotency_key, battle_id)
           values ($1, 'GIFT_RECEIVED', $2, $3, $4, $5)`,
          [
            input.recipientUserId,
            input.creatorShareFcfa,
            input.idempotencyKey,
            `gift-credit:${input.idempotencyKey}`,
            input.battleId,
          ],
        );
      }

      result = { newBalance: balance - input.priceFcfa, duplicate: false };
    });

    return result;
  }

  async getRevenueSummary(): Promise<RevenueSummary> {
    const result = await this.pool.query<Record<string, string | number>>(`
      select
        coalesce(sum(amount_fcfa), 0) as total_confirmed_fcfa,
        coalesce(sum(case when purpose = 'WALLET_TOPUP' then amount_fcfa else 0 end), 0) as topups_fcfa,
        coalesce(sum(case when purpose = 'TOURNAMENT_ENTRY' then amount_fcfa else 0 end), 0) as tournament_entries_fcfa,
        coalesce(sum(case when purpose = 'B2B_PACKAGE' then amount_fcfa else 0 end), 0) as b2b_packages_fcfa,
        coalesce(sum(arene_revenue_fcfa), 0) as arene_revenue_fcfa,
        coalesce(sum(prize_pool_fcfa), 0) as prize_pool_total_fcfa,
        count(*) as confirmed_count
      from mobile_money_payments
      where status = 'SUCCEEDED'
    `);
    const row = result.rows[0] ?? {};
    return {
      totalConfirmedFcfa: Number(row.total_confirmed_fcfa ?? 0),
      topupsFcfa: Number(row.topups_fcfa ?? 0),
      tournamentEntriesFcfa: Number(row.tournament_entries_fcfa ?? 0),
      b2bPackagesFcfa: Number(row.b2b_packages_fcfa ?? 0),
      areneRevenueFcfa: Number(row.arene_revenue_fcfa ?? 0),
      prizePoolTotalFcfa: Number(row.prize_pool_total_fcfa ?? 0),
      confirmedPaymentsCount: Number(row.confirmed_count ?? 0),
    };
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

function mapPaymentRow(row: Record<string, unknown>): PaymentRow {
  return {
    id: String(row.id),
    idempotencyKey: String(row.idempotency_key),
    provider: row.provider as PaymentProvider,
    providerTxId: row.provider_tx_id ? String(row.provider_tx_id) : null,
    purpose: row.purpose as PaymentPurpose,
    userId: String(row.user_id),
    tournamentId: row.tournament_id ? String(row.tournament_id) : null,
    amountFcfa: Number(row.amount_fcfa),
    providerFeeFcfa: Number(row.provider_fee_fcfa ?? 0),
    areneRevenueFcfa: Number(row.arene_revenue_fcfa ?? 0),
    prizePoolFcfa: Number(row.prize_pool_fcfa ?? 0),
    phoneNumber: String(row.phone_number),
    status: row.status as PaymentStatus,
    checkoutUrl: row.checkout_url ? String(row.checkout_url) : null,
    metadata: (row.metadata as Record<string, unknown>) ?? {},
    createdAt: String(row.created_at),
    confirmedAt: row.confirmed_at ? String(row.confirmed_at) : null,
  };
}

function mapLedgerRow(row: Record<string, unknown>): WalletLedgerRow {
  return {
    id: Number(row.id),
    userId: String(row.user_id),
    entryType: String(row.entry_type),
    amountCredits: Number(row.amount_credits),
    referenceId: String(row.reference_id),
    battleId: row.battle_id ? String(row.battle_id) : null,
    tournamentId: row.tournament_id ? String(row.tournament_id) : null,
    createdAt: String(row.created_at),
  };
}
