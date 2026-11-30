import assert from "node:assert/strict";
import { createHmac } from "node:crypto";
import { test } from "node:test";
import { RuleViolation } from "../battle/errors.ts";
import {
  assertCanSendGift,
  DAILY_GIFT_SPEND_CAP_FCFA,
  findGiftItem,
  findTopupPack,
  normalizeBeninPhone,
  splitEntryFeePayment,
  verifyWebhookSignature,
} from "./payments.ts";

test("normalisation des numéros Mobile Money du Bénin (8 et 10 chiffres, +229)", () => {
  assert.equal(normalizeBeninPhone("01 97 12 34 56"), "+2290197123456");
  assert.equal(normalizeBeninPhone("+229 01 66 55 44 33"), "+2290166554433");
  assert.equal(normalizeBeninPhone("97123456"), "+2290197123456");
  assert.throws(
    () => normalizeBeninPhone("1234"),
    (err: unknown) => err instanceof RuleViolation && err.code === "PHONE_INVALID",
  );
});

test("packs FCFA, split des frais d'inscription et plafond journalier des cadeaux", () => {
  const pack = findTopupPack("pack_1000");
  assert.equal(pack.amountFcfa, 1000);
  assert.equal(pack.credits, 1000);

  const split = splitEntryFeePayment(2000, 2500);
  assert.deepEqual(split, { areneRevenueFcfa: 500, prizePoolFcfa: 1500 });

  const lion = findGiftItem("lion_royal");
  assert.equal(lion.creatorShareFcfa + lion.areneShareFcfa, lion.priceFcfa);

  assert.doesNotThrow(() =>
    assertCanSendGift({ balanceCredits: 5000, spentTodayFcfa: 10000, gift: lion }),
  );
  assert.throws(
    () => assertCanSendGift({ balanceCredits: 500, spentTodayFcfa: 0, gift: lion }),
    (err: unknown) => err instanceof RuleViolation && err.code === "INSUFFICIENT_BALANCE",
  );
  assert.throws(
    () => assertCanSendGift({ balanceCredits: 100_000, spentTodayFcfa: DAILY_GIFT_SPEND_CAP_FCFA - 500, gift: lion }),
    (err: unknown) => err instanceof RuleViolation && err.code === "DAILY_LIMIT_REACHED",
  );
});

test("vérification HMAC des webhooks FedaPay et KkiaPay : accepte valide, rejette falsifié ou vide", () => {
  const secret = "whsec_test_cotonou_2026";
  const body = JSON.stringify({ event: "transaction.approved", metadata: { paymentId: "p-1" } });

  const timestamp = "1732920000";
  const fedapayHex = createHmac("sha256", secret).update(`${timestamp}.${body}`).digest("hex");
  assert.equal(
    verifyWebhookSignature({
      provider: "FEDAPAY",
      rawBody: body,
      signatureHeader: `t=${timestamp},s=${fedapayHex}`,
      secret,
    }),
    true,
  );
  assert.equal(
    verifyWebhookSignature({
      provider: "FEDAPAY",
      rawBody: `${body} `,
      signatureHeader: `t=${timestamp},s=${fedapayHex}`,
      secret,
    }),
    false,
  );

  const kkiapayHex = createHmac("sha256", secret).update(body).digest("hex");
  assert.equal(
    verifyWebhookSignature({
      provider: "KKIAPAY",
      rawBody: body,
      signatureHeader: `sha256=${kkiapayHex}`,
      secret,
    }),
    true,
  );
  assert.equal(
    verifyWebhookSignature({
      provider: "KKIAPAY",
      rawBody: body,
      signatureHeader: undefined,
      secret,
    }),
    false,
  );
});
