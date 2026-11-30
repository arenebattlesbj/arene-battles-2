import type { GiftTier } from "@arene/contracts";
import { createHmac, timingSafeEqual } from "node:crypto";
import { RuleViolation } from "../battle/errors.ts";

export type PaymentProvider = "FEDAPAY" | "KKIAPAY" | "SANDBOX";
export type PaymentPurpose = "WALLET_TOPUP" | "TOURNAMENT_ENTRY" | "B2B_PACKAGE";
export type PaymentStatus = "PENDING" | "SUCCEEDED" | "FAILED" | "CANCELLED";

export interface TopupPack {
  code: string;
  label: string;
  amountFcfa: number;
  credits: number;
}

export interface GiftItem {
  code: string;
  label: string;
  priceFcfa: number;
  tier: GiftTier;
  energyGain: number;
  creatorShareFcfa: number;
  areneShareFcfa: number;
}

export const TOPUP_PACKS: readonly TopupPack[] = [
  { code: "pack_500", label: "Soutien Express", amountFcfa: 500, credits: 500 },
  { code: "pack_1000", label: "Élan Arène", amountFcfa: 1000, credits: 1000 },
  { code: "pack_2500", label: "Flamme de Cotonou", amountFcfa: 2500, credits: 2500 },
  { code: "pack_5000", label: "Tambour d'Or", amountFcfa: 5000, credits: 5000 },
];

/**
 * Catalogue des cadeaux Arène :
 * 1 crédit = 1 FCFA. Les cadeaux donnent de l'énergie et la Coupe des Supporters,
 * jamais de voix au duel officiel (D-007, D-012).
 */
export const GIFT_CATALOG: readonly GiftItem[] = [
  {
    code: "etincelle",
    label: "Étincelle",
    priceFcfa: 100,
    tier: "STANDARD",
    energyGain: 100,
    creatorShareFcfa: 70,
    areneShareFcfa: 30,
  },
  {
    code: "tambour_nuit",
    label: "Tambour de Nuit",
    priceFcfa: 500,
    tier: "RARE",
    energyGain: 600,
    creatorShareFcfa: 350,
    areneShareFcfa: 150,
  },
  {
    code: "couronne_flamme",
    label: "Couronne de Flamme",
    priceFcfa: 1500,
    tier: "RARE",
    energyGain: 1800,
    creatorShareFcfa: 1050,
    areneShareFcfa: 450,
  },
  {
    code: "lion_royal",
    label: "Lion Royal",
    priceFcfa: 3000,
    tier: "LEGENDARY",
    energyGain: 4000,
    creatorShareFcfa: 2100,
    areneShareFcfa: 900,
  },
];

/** Plafond journalier de protection contre les achats impulsifs (D-012 / jeu responsable). */
export const DAILY_GIFT_SPEND_CAP_FCFA = 50_000;

/**
 * Normalise un numéro béninois (+229) pour MTN MoMo / Moov Money / Celtiis.
 * Accepte `01XXXXXXXX` (10 chiffres, nouveau plan national), `XXXXXXXX` (8 chiffres) ou `+229...`.
 */
export function normalizeBeninPhone(raw: string): string {
  const digits = raw.replaceAll(/[\s\-().+]/g, "");
  const local = digits.startsWith("229") ? digits.slice(3) : digits;

  if (/^01\d{8}$/.test(local)) {
    return `+229${local}`;
  }
  if (/^\d{8}$/.test(local)) {
    return `+22901${local}`;
  }
  throw new RuleViolation(
    "PHONE_INVALID",
    "Numéro Mobile Money Bénin invalide (ex. 01 97 00 00 00 ou +229 01 97 00 00 00).",
  );
}

export function findTopupPack(packCode: string): TopupPack {
  const pack = TOPUP_PACKS.find((item) => item.code === packCode);
  if (!pack) {
    throw new RuleViolation("PACK_UNKNOWN", `Pack de recharge inconnu : ${packCode}`);
  }
  return pack;
}

export function findGiftItem(itemCode: string): GiftItem {
  const gift = GIFT_CATALOG.find((item) => item.code === itemCode);
  if (!gift) {
    throw new RuleViolation("GIFT_UNKNOWN", `Cadeau inconnu : ${itemCode}`);
  }
  return gift;
}

export function splitEntryFeePayment(entryFeeFcfa: number, commissionBps: number): {
  areneRevenueFcfa: number;
  prizePoolFcfa: number;
} {
  if (!Number.isInteger(entryFeeFcfa) || entryFeeFcfa <= 0) {
    throw new RuleViolation("AMOUNT_INVALID", "Le montant d'inscription doit être un entier positif en FCFA.");
  }
  if (!Number.isInteger(commissionBps) || commissionBps < 0 || commissionBps > 5000) {
    throw new RuleViolation("COMMISSION_INVALID", "Taux de commission invalide.");
  }
  const areneRevenueFcfa = Math.floor((entryFeeFcfa * commissionBps) / 10_000);
  return {
    areneRevenueFcfa,
    prizePoolFcfa: entryFeeFcfa - areneRevenueFcfa,
  };
}

export function assertCanSendGift(params: {
  balanceCredits: number;
  spentTodayFcfa: number;
  gift: GiftItem;
}): void {
  if (params.balanceCredits < params.gift.priceFcfa) {
    throw new RuleViolation(
      "INSUFFICIENT_BALANCE",
      `Solde insuffisant (${params.balanceCredits} FCFA disponibles, ${params.gift.priceFcfa} FCFA requis).`,
    );
  }
  if (params.spentTodayFcfa + params.gift.priceFcfa > DAILY_GIFT_SPEND_CAP_FCFA) {
    throw new RuleViolation(
      "DAILY_LIMIT_REACHED",
      `Plafond journalier de soutien atteint (${DAILY_GIFT_SPEND_CAP_FCFA} FCFA / jour).`,
    );
  }
}

/**
 * Vérification cryptographique en temps constant d'une signature HMAC-SHA256 FedaPay ou KkiaPay.
 * FedaPay envoie généralement `t=<timestamp>,s=<hex>` ; accepte aussi un digest hex brut.
 */
export function verifyWebhookSignature(params: {
  provider: "FEDAPAY" | "KKIAPAY";
  rawBody: string;
  signatureHeader: string | undefined;
  secret: string;
}): boolean {
  const { provider, rawBody, signatureHeader, secret } = params;
  if (!secret || !signatureHeader) return false;

  if (provider === "FEDAPAY") {
    const parts = Object.fromEntries(
      signatureHeader.split(",").map((part) => {
        const [k, v] = part.trim().split("=");
        return [k ?? "", v ?? ""];
      }),
    );
    if (parts.t && parts.s) {
      const signedPayload = `${parts.t}.${rawBody}`;
      const expected = createHmac("sha256", secret).update(signedPayload).digest("hex");
      return safeHexEqual(parts.s, expected);
    }
  }

  const cleaned = signatureHeader.replace(/^sha256=/i, "").trim();
  const expected = createHmac("sha256", secret).update(rawBody).digest("hex");
  if (safeHexEqual(cleaned, expected)) return true;

  // KkiaPay supporte parfois le secret webhook transmis directement en en-tête x-kkiapay-secret.
  if (provider === "KKIAPAY") {
    return safeUtf8Equal(signatureHeader.trim(), secret);
  }
  return false;
}

function safeHexEqual(a: string, b: string): boolean {
  if (!/^[0-9a-f]+$/i.test(a) || !/^[0-9a-f]+$/i.test(b) || a.length !== b.length) {
    return false;
  }
  return timingSafeEqual(Buffer.from(a.toLowerCase(), "hex"), Buffer.from(b.toLowerCase(), "hex"));
}

function safeUtf8Equal(a: string, b: string): boolean {
  const left = Buffer.from(a, "utf8");
  const right = Buffer.from(b, "utf8");
  return left.length === right.length && timingSafeEqual(left, right);
}
