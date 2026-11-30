import assert from "node:assert/strict";
import { test } from "node:test";
import { loadConfig } from "../config.ts";
import {
  hasAccountCapacity,
  hasValidVerificationCode,
  isDisposableEmail,
  isValidDeviceKey,
  isValidEmail,
  isValidPassword,
  isValidPhone,
  isValidPseudo,
  normalizeEmail,
} from "./auth.ts";

test("l'adresse e-mail est normalisée et vérifiée", () => {
  assert.equal(normalizeEmail("  Afi@Example.com "), "afi@example.com");
  assert.equal(isValidEmail("a@example.bj"), true);
  assert.equal(isValidEmail("sans-arobase"), false);
  assert.equal(isValidEmail("a@b"), false);
});

test("les mots de passe et pseudos respectent les formats prévus", () => {
  assert.equal(isValidPassword("12345678"), true);
  assert.equal(isValidPassword("court"), false);
  assert.equal(isValidPseudo("Afi_2026"), true);
  assert.equal(isValidPseudo("ab"), false);
  assert.equal(isValidPseudo("pseudo!"), false);
});

test("les domaines jetables sont refusés sans distinguer les majuscules", () => {
  assert.equal(isDisposableEmail("test@YOPMAIL.COM"), true);
  assert.equal(isDisposableEmail("test@example.com"), false);
});

test("un code exige six chiffres, une expiration future et moins de cinq essais", () => {
  const now = new Date("2026-10-30T10:00:00Z");
  assert.equal(hasValidVerificationCode("123456", "123456", new Date(now.getTime() + 1), 4, now), true);
  assert.equal(hasValidVerificationCode("123456", "654321", new Date(now.getTime() + 1), 0, now), false);
  assert.equal(hasValidVerificationCode("12345x", "12345x", new Date(now.getTime() + 1), 0, now), false);
  assert.equal(hasValidVerificationCode("123456", "123456", now, 0, now), false);
  assert.equal(hasValidVerificationCode("123456", "123456", new Date(now.getTime() + 1), 5, now), false);
});

test("l'identité déclarée de développement n'est autorisée que dans les tests", () => {
  assert.equal(loadConfig({ NODE_ENV: "test", ARENE_DEV_IDENTITY: "1" }).devIdentity, true);
  assert.equal(loadConfig({ NODE_ENV: "development", ARENE_DEV_IDENTITY: "1" }).devIdentity, false);
  assert.equal(loadConfig({ NODE_ENV: "production", ARENE_DEV_IDENTITY: "1" }).devIdentity, false);
});

test("trois comptes sur trente jours passent, le quatrième est refusé", () => {
  assert.equal(hasAccountCapacity(0), true);
  assert.equal(hasAccountCapacity(2), true);
  assert.equal(hasAccountCapacity(3), false);
});

test("les clés d'appareil et les téléphones facultatifs sont validés", () => {
  assert.equal(isValidDeviceKey("device-key-123"), true);
  assert.equal(isValidDeviceKey("short"), false);
  assert.equal(isValidPhone("+22901234567"), true);
  assert.equal(isValidPhone("letters"), false);
});
