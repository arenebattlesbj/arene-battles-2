import { DISPOSABLE_EMAIL_DOMAINS } from "./domaines-jetables.ts";

const EMAIL_PATTERN = /^[^\s@]+@[^\s@]+\.[^\s@]+$/u;
const PSEUDO_PATTERN = /^[\p{L}\p{N}._]{3,24}$/u;
const CODE_PATTERN = /^\d{6}$/u;

export function normalizeEmail(email: string): string {
  return email.trim().toLowerCase();
}

export function isValidEmail(email: string): boolean {
  const normalized = normalizeEmail(email);
  return normalized.length <= 254 && EMAIL_PATTERN.test(normalized);
}

export function isDisposableEmail(email: string): boolean {
  const domain = normalizeEmail(email).split("@").at(-1);
  return domain !== undefined && DISPOSABLE_EMAIL_DOMAINS.has(domain);
}

export function isValidPassword(password: string): boolean {
  return password.length >= 8 && password.length <= 128;
}

export function isValidPseudo(pseudo: string): boolean {
  return PSEUDO_PATTERN.test(pseudo);
}

export function isValidDeviceKey(deviceKey: string): boolean {
  return deviceKey.trim().length >= 8 && deviceKey.length <= 200;
}

export function hasValidVerificationCode(
  code: string,
  expectedCode: string,
  expiresAt: Date,
  attempts: number,
  now: Date,
): boolean {
  return CODE_PATTERN.test(code) && code === expectedCode && attempts < 5 && expiresAt.getTime() > now.getTime();
}

export function hasAccountCapacity(accountsCreatedInLast30Days: number): boolean {
  return Number.isInteger(accountsCreatedInLast30Days) && accountsCreatedInLast30Days >= 0 && accountsCreatedInLast30Days < 3;
}

export function isValidPhone(phone: string): boolean {
  return /^\+?[0-9]{7,15}$/u.test(phone);
}
