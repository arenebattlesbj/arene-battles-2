import type { Side } from "@arene/contracts";
import { Inject, Injectable, NotFoundException, ServiceUnavailableException, UnauthorizedException } from "@nestjs/common";
import { randomUUID } from "node:crypto";
import { BattlesService } from "../battle/battles.service.ts";
import { RuleViolation } from "../battle/errors.ts";
import { CLOCK, type Clock } from "../clock.ts";
import { CONFIG, type AppConfig } from "../config.ts";
import { TournamentRepository } from "../tournament/tournament.repository.ts";
import {
  assertCanSendGift,
  DAILY_GIFT_SPEND_CAP_FCFA,
  findGiftItem,
  findTopupPack,
  normalizeBeninPhone,
  splitEntryFeePayment,
  verifyWebhookSignature,
  type PaymentProvider,
  type PaymentPurpose,
} from "./payments.ts";
import { PaymentsRepository, type PaymentRow, type RevenueSummary, type WalletLedgerRow } from "./payments.repository.ts";

export interface CheckoutInput {
  idempotencyKey: string;
  provider: "FEDAPAY" | "KKIAPAY";
  purpose: PaymentPurpose;
  phoneNumber: string;
  packCode?: string;
  tournamentId?: string;
  amountFcfa?: number;
}

export interface SendGiftInput {
  idempotencyKey: string;
  battleId: string;
  side: Side;
  recipientUserId: string;
  donorName: string;
  itemCode: string;
}

@Injectable()
export class PaymentsService {
  private readonly repository: PaymentsRepository;
  private readonly tournaments: TournamentRepository;
  private readonly battles: BattlesService;
  private readonly clock: Clock;
  private readonly config: AppConfig;

  constructor(
    repository: PaymentsRepository,
    tournaments: TournamentRepository,
    battles: BattlesService,
    @Inject(CLOCK) clock: Clock,
    @Inject(CONFIG) config: AppConfig,
  ) {
    this.repository = repository;
    this.tournaments = tournaments;
    this.battles = battles;
    this.clock = clock;
    this.config = config;
  }

  async createCheckout(userId: string, input: CheckoutInput): Promise<PaymentRow> {
    const existing = await this.repository.findByIdempotencyKey(input.idempotencyKey);
    if (existing) return existing;

    const normalizedPhone = normalizeBeninPhone(input.phoneNumber);
    let amountFcfa = 0;
    let areneRevenueFcfa = 0;
    let prizePoolFcfa = 0;
    let tournamentId: string | null = null;
    const metadata: Record<string, unknown> = {};

    if (input.purpose === "WALLET_TOPUP") {
      if (!input.packCode) throw new RuleViolation("PACK_REQUIRED", "Choisis un pack de recharge FCFA.");
      const pack = findTopupPack(input.packCode);
      amountFcfa = pack.amountFcfa;
      metadata.packCode = pack.code;
    } else if (input.purpose === "TOURNAMENT_ENTRY") {
      if (!input.tournamentId) throw new RuleViolation("TOURNAMENT_REQUIRED", "Identifiant du tournoi requis.");
      const tournament = await this.tournaments.findTournament(input.tournamentId);
      if (!tournament) throw new NotFoundException("Tournoi introuvable.");
      if (tournament.entryFeeFcfa <= 0) {
        throw new RuleViolation("TOURNAMENT_FREE", "L'inscription à ce tournoi est gratuite.");
      }
      const split = splitEntryFeePayment(tournament.entryFeeFcfa, tournament.areneCommissionBps);
      amountFcfa = tournament.entryFeeFcfa;
      areneRevenueFcfa = split.areneRevenueFcfa;
      prizePoolFcfa = split.prizePoolFcfa;
      tournamentId = tournament.id;
    } else {
      if (!input.amountFcfa || !Number.isInteger(input.amountFcfa) || input.amountFcfa < 1000) {
        throw new RuleViolation("B2B_AMOUNT_INVALID", "Montant B2B minimum : 1 000 FCFA.");
      }
      amountFcfa = input.amountFcfa;
      areneRevenueFcfa = amountFcfa;
      tournamentId = input.tournamentId ?? null;
    }

    const { effectiveProvider, providerTxId, checkoutUrl } = await this.initiateGateway({
      provider: input.provider,
      amountFcfa,
      phoneNumber: normalizedPhone,
      reference: input.idempotencyKey,
      purpose: input.purpose,
    });

    return this.repository.createPayment({
      idempotencyKey: input.idempotencyKey,
      provider: effectiveProvider,
      providerTxId,
      purpose: input.purpose,
      userId,
      tournamentId,
      amountFcfa,
      areneRevenueFcfa,
      prizePoolFcfa,
      phoneNumber: normalizedPhone,
      checkoutUrl,
      metadata,
    });
  }

  async handleWebhook(
    provider: "FEDAPAY" | "KKIAPAY",
    rawBody: string,
    signatureHeader: string | undefined,
    payload: Record<string, unknown>,
  ): Promise<{ received: true; paymentId: string; alreadyConfirmed: boolean }> {
    const secret = provider === "FEDAPAY" ? this.config.fedapayWebhookSecret : this.config.kkiapayWebhookSecret;
    if (!verifyWebhookSignature({ provider, rawBody, signatureHeader, secret })) {
      throw new UnauthorizedException("Signature webhook Mobile Money invalide.");
    }

    const providerTxId = extractProviderTxId(payload);
    const metadataPaymentId = extractMetadataPaymentId(payload);
    const status = extractProviderSuccess(payload);
    if (!status) {
      return { received: true, paymentId: metadataPaymentId ?? providerTxId ?? "ignored", alreadyConfirmed: false };
    }

    const payment =
      (metadataPaymentId ? await this.repository.findById(metadataPaymentId) : null) ??
      (providerTxId ? await this.repository.findByProviderTxId(providerTxId) : null);

    if (!payment) {
      throw new NotFoundException("Transaction Mobile Money introuvable.");
    }

    const confirmed = await this.repository.confirmPaymentIdempotent(payment.id, providerTxId, this.clock.now());
    return {
      received: true,
      paymentId: confirmed.payment.id,
      alreadyConfirmed: confirmed.alreadyConfirmed,
    };
  }

  async confirmSandboxPayment(paymentId: string): Promise<PaymentRow> {
    if (this.config.paymentMode !== "sandbox" || this.config.nodeEnv === "production") {
      throw new UnauthorizedException("Confirmation sandbox désactivée hors mode test.");
    }
    const existing = await this.repository.findById(paymentId);
    if (!existing) throw new NotFoundException("Paiement introuvable.");
    const confirmed = await this.repository.confirmPaymentIdempotent(
      paymentId,
      existing.providerTxId ?? `sandbox_${paymentId}`,
      this.clock.now(),
    );
    return confirmed.payment;
  }

  async getWalletSummary(userId: string): Promise<{
    balanceCredits: number;
    spentTodayFcfa: number;
    dailyCapFcfa: number;
    history: WalletLedgerRow[];
  }> {
    const dayStart = startOfUtcDay(this.clock.now());
    const [balanceCredits, spentTodayFcfa, history] = await Promise.all([
      this.repository.getWalletBalance(userId),
      this.repository.getSpentTodayFcfa(userId, dayStart),
      this.repository.listWalletHistory(userId),
    ]);
    return {
      balanceCredits,
      spentTodayFcfa,
      dailyCapFcfa: DAILY_GIFT_SPEND_CAP_FCFA,
      history,
    };
  }

  /**
   * Envoie un cadeau payé par le portefeuille vérifié.
   * Garantit atomiquement le débit avant de déclencher l'effet énergie/Coupe des Supporters (sans voix).
   */
  async sendBattleGift(
    senderUserId: string,
    input: SendGiftInput,
  ): Promise<{ giftId: string; newBalance: number; itemCode: string; energyGain: number }> {
    const gift = findGiftItem(input.itemCode);
    const dayStart = startOfUtcDay(this.clock.now());

    // Pré-contrôle lisible côté règles pures
    const [balanceCredits, spentTodayFcfa] = await Promise.all([
      this.repository.getWalletBalance(senderUserId),
      this.repository.getSpentTodayFcfa(senderUserId, dayStart),
    ]);
    assertCanSendGift({ balanceCredits, spentTodayFcfa, gift });

    let debit: { newBalance: number; duplicate: boolean };
    try {
      debit = await this.repository.recordGiftTransfer({
        idempotencyKey: input.idempotencyKey,
        senderUserId,
        recipientUserId: input.recipientUserId,
        battleId: input.battleId,
        priceFcfa: gift.priceFcfa,
        creatorShareFcfa: gift.creatorShareFcfa,
        dayStart,
        dailyCapFcfa: DAILY_GIFT_SPEND_CAP_FCFA,
      });
    } catch (error) {
      if (error instanceof Error && error.message.startsWith("INSUFFICIENT_BALANCE")) {
        throw new RuleViolation("INSUFFICIENT_BALANCE", "Solde insuffisant pour envoyer ce cadeau.");
      }
      if (error instanceof Error && error.message === "DAILY_LIMIT_REACHED") {
        throw new RuleViolation("DAILY_LIMIT_REACHED", "Plafond journalier de soutien atteint.");
      }
      throw error;
    }

    if (!debit.duplicate) {
      await this.battles.confirmGift(input.battleId, {
        giftId: input.idempotencyKey,
        side: input.side,
        donorId: senderUserId,
        donorName: input.donorName,
        itemCode: gift.code,
        giftTier: gift.tier,
        energyGain: gift.energyGain,
      });
    }

    return {
      giftId: input.idempotencyKey,
      newBalance: debit.newBalance,
      itemCode: gift.code,
      energyGain: gift.energyGain,
    };
  }

  getRevenueSummary(): Promise<RevenueSummary> {
    return this.repository.getRevenueSummary();
  }

  private async initiateGateway(params: {
    provider: "FEDAPAY" | "KKIAPAY";
    amountFcfa: number;
    phoneNumber: string;
    reference: string;
    purpose: PaymentPurpose;
  }): Promise<{ effectiveProvider: PaymentProvider; providerTxId: string; checkoutUrl: string }> {
    if (this.config.paymentMode === "sandbox") {
      const txId = `sbx_${params.provider.toLowerCase()}_${randomUUID().slice(0, 12)}`;
      return {
        effectiveProvider: params.provider,
        providerTxId: txId,
        checkoutUrl: `https://sandbox.arene.bj/mobile-money/${txId}`,
      };
    }

    if (params.provider === "FEDAPAY") {
      if (!this.config.fedapaySecretKey) {
        throw new ServiceUnavailableException("Passerelle FedaPay non configurée.");
      }
      const response = await fetch("https://api.fedapay.com/v1/transactions", {
        method: "POST",
        headers: {
          Authorization: `Bearer ${this.config.fedapaySecretKey}`,
          "Content-Type": "application/json",
        },
        body: JSON.stringify({
          description: `Arène ${params.purpose}`,
          amount: params.amountFcfa,
          currency: { iso: "XOF" },
          custom_metadata: { idempotency_key: params.reference },
          customer: { phone_number: { number: params.phoneNumber, country: "bj" } },
        }),
      });
      if (!response.ok) {
        throw new ServiceUnavailableException("Échec d'initialisation FedaPay.");
      }
      const json = (await response.json()) as { v1?: { transaction?: { id?: number | string; reference?: string } } };
      const txId = String(json.v1?.transaction?.id ?? json.v1?.transaction?.reference ?? randomUUID());
      return {
        effectiveProvider: "FEDAPAY",
        providerTxId: `fedapay_${txId}`,
        checkoutUrl: `https://process.fedapay.com/${txId}`,
      };
    }

    if (!this.config.kkiapayPrivateKey || !this.config.kkiapaySecret) {
      throw new ServiceUnavailableException("Passerelle KkiaPay non configurée.");
    }
    const txId = `kkiapay_${randomUUID().slice(0, 12)}`;
    return {
      effectiveProvider: "KKIAPAY",
      providerTxId: txId,
      checkoutUrl: `https://widget.kkiapay.me/?amount=${params.amountFcfa}&phone=${encodeURIComponent(params.phoneNumber)}`,
    };
  }
}

function startOfUtcDay(date: Date): Date {
  return new Date(Date.UTC(date.getUTCFullYear(), date.getUTCMonth(), date.getUTCDate(), 0, 0, 0, 0));
}

function extractProviderTxId(payload: Record<string, unknown>): string | null {
  const entity = payload.entity as Record<string, unknown> | undefined;
  const candidate = payload.transactionId ?? payload.id ?? entity?.id ?? entity?.reference;
  return candidate !== undefined && candidate !== null ? String(candidate) : null;
}

function extractMetadataPaymentId(payload: Record<string, unknown>): string | null {
  const metadata = (payload.metadata ?? payload.custom_metadata) as Record<string, unknown> | undefined;
  const id = metadata?.paymentId ?? metadata?.payment_id ?? payload.paymentId;
  return typeof id === "string" && id.length > 0 ? id : null;
}

function extractProviderSuccess(payload: Record<string, unknown>): boolean {
  const status = String(payload.status ?? payload.event ?? payload.name ?? "").toLowerCase();
  return (
    payload.isSuccess === true ||
    status === "approved" ||
    status === "succeeded" ||
    status === "transaction.approved" ||
    status === "success"
  );
}
