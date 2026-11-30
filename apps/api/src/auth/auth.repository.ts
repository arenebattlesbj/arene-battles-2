import { ConflictException, Inject, Injectable, UnauthorizedException } from "@nestjs/common";
import { timingSafeEqual } from "node:crypto";
import type { Pool, PoolClient } from "pg";
import { DB_POOL } from "../db/database.ts";
import { hasAccountCapacity } from "./auth.ts";

export type AuthRole = "membre" | "createur_verifie" | "regie" | "admin";
export type EmailCodePurpose =
  | "verification"
  | "password_reset"
  | "login_2fa"
  | "email_change"
  | "security_confirmation"
  | "account_delete";
export type IdentityProvider = "google" | "facebook";

export interface AuthUser {
  id: string;
  email: string;
  emailVerifiedAt: Date | null;
  passwordHash: string;
  pseudo: string;
  phone: string | null;
  status: "active" | "suspended" | "deletion_pending" | "deleted";
  createdAt: Date;
  roles: AuthRole[];
  twoFactorEnabled: boolean;
}

interface UserRow {
  id: string;
  email: string;
  email_verified_at: Date | null;
  password_hash: string;
  pseudo: string;
  phone: string | null;
  status: "active" | "suspended" | "deletion_pending" | "deleted";
  created_at: Date;
  two_factor_enabled: boolean;
}

export interface AuthDevice {
  id: string;
  name: string;
  platform: string;
  firstSeenAt: Date;
  lastSeenAt: Date;
  current: boolean;
}

export class DeviceAccountLimitError extends Error {
  override name = "DeviceAccountLimitError";
}

@Injectable()
export class AuthRepository {
  private readonly pool: Pool;

  constructor(@Inject(DB_POOL) pool: Pool) {
    this.pool = pool;
  }

  async createEmailAccount(input: {
    email: string;
    passwordHash: string;
    pseudo: string;
    phone: string | null;
    deviceKey: string;
    codeHash: string;
  }): Promise<string> {
    return this.transaction(async (client) => {
      await this.lockDevice(client, input.deviceKey);
      if (!(await this.hasDeviceCapacity(client, input.deviceKey))) throw new DeviceAccountLimitError();
      const result = await client.query<{ id: string }>(
        "insert into users (email, password_hash, pseudo, phone) values ($1, $2, $3, $4) returning id",
        [input.email, input.passwordHash, input.pseudo, input.phone],
      );
      const userId = result.rows[0]!.id;
      await client.query("insert into user_roles (user_id, role) values ($1, 'membre')", [userId]);
      await this.upsertDevice(client, userId, input.deviceKey, "unknown");
      await client.query(
        "insert into email_codes (user_id, code_hash, purpose, expires_at) values ($1, $2, 'verification', now() + interval '15 minutes')",
        [userId, input.codeHash],
      );
      return userId;
    });
  }

  async findUserByEmail(email: string): Promise<AuthUser | null> {
    const result = await this.pool.query<UserRow>("select * from users where email = $1", [email]);
    return result.rows[0] ? this.withRoles(this.pool, result.rows[0]) : null;
  }

  async findUserByIdentifier(identifier: string): Promise<AuthUser | null> {
    const result = await this.pool.query<UserRow>(
      "select * from users where email = $1 or phone = $1 limit 1",
      [identifier],
    );
    return result.rows[0] ? this.withRoles(this.pool, result.rows[0]) : null;
  }

  async userById(userId: string): Promise<AuthUser | null> {
    const result = await this.pool.query<UserRow>("select * from users where id = $1", [userId]);
    return result.rows[0] ? this.withRoles(this.pool, result.rows[0]) : null;
  }

  async createEmailCode(userId: string, purpose: EmailCodePurpose, codeHash: string): Promise<void> {
    await this.transaction(async (client) => {
      await client.query(
        "update email_codes set consumed_at = now() where user_id = $1 and purpose = $2 and consumed_at is null",
        [userId, purpose],
      );
      await client.query(
        "insert into email_codes (user_id, code_hash, purpose, expires_at) values ($1, $2, $3, now() + interval '15 minutes')",
        [userId, codeHash, purpose],
      );
    });
  }

  async consumeEmailCode(
    email: string,
    purpose: EmailCodePurpose,
    codeHash: string,
    passwordHash?: string,
    now = new Date(),
  ): Promise<AuthUser | null> {
    return this.transaction(async (client) => {
      const result = await client.query<
        UserRow & { code_id: string; code_hash: string; expires_at: Date; attempts: number; consumed_at: Date | null }
      >(
        `select u.*, c.id as code_id, c.code_hash, c.expires_at, c.attempts, c.consumed_at
         from users u
         join lateral (
           select id, code_hash, expires_at, attempts, consumed_at
           from email_codes
           where user_id = u.id and purpose = $2
           order by created_at desc
           limit 1
           for update
         ) c on true
         where u.email = $1
         for update of u`,
        [email, purpose],
      );
      const row = result.rows[0];
      if (!row || row.consumed_at || row.attempts >= 5 || row.expires_at.getTime() <= now.getTime()) return null;

      const expected = Buffer.from(row.code_hash, "hex");
      const received = Buffer.from(codeHash, "hex");
      const matches = expected.length === received.length && timingSafeEqual(expected, received);
      if (!matches) {
        await client.query("update email_codes set attempts = attempts + 1 where id = $1", [row.code_id]);
        return null;
      }

      await client.query("update email_codes set consumed_at = now() where id = $1", [row.code_id]);
      if (purpose === "verification") {
        await client.query("update users set email_verified_at = now() where id = $1 and email_verified_at is null", [row.id]);
      } else if (passwordHash) {
        await client.query("update users set password_hash = $2 where id = $1", [row.id, passwordHash]);
        await client.query(
          "update devices set revoked_at = now(), auth_version = auth_version + 1 where user_id = $1 and revoked_at is null",
          [row.id],
        );
        await client.query("update refresh_tokens set revoked_at = now() where user_id = $1 and revoked_at is null", [row.id]);
      }
      const updated = await client.query<UserRow>("select * from users where id = $1", [row.id]);
      const user = updated.rows[0];
      return user ? this.withRoles(client, user) : null;
    });
  }

  async resolveIdentity(input: {
    provider: IdentityProvider;
    providerId: string;
    email: string;
    pseudo: string;
    deviceKey: string;
    platform: string;
  }): Promise<{ user: AuthUser; knownDevice: boolean }> {
    return this.transaction(async (client) => {
      await this.lockDevice(client, input.deviceKey);
      const knownDeviceResult = await client.query(
        "select 1 from devices where user_id = (select user_id from auth_identities where provider = $1 and provider_id = $2) and device_key = $3 and revoked_at is null",
        [input.provider, input.providerId, input.deviceKey],
      );
      const knownDevice = knownDeviceResult.rows.length > 0;
      const identity = await client.query<{ user_id: string }>(
        "select user_id from auth_identities where provider = $1 and provider_id = $2 for update",
        [input.provider, input.providerId],
      );
      if (identity.rows[0]) {
        const existing = await client.query<UserRow>("select * from users where id = $1 and status = 'active'", [
          identity.rows[0].user_id,
        ]);
        if (!existing.rows[0]) throw new UnauthorizedException("Compte de fournisseur indisponible.");
        return { user: await this.withRoles(client, existing.rows[0]), knownDevice };
      }

      const byEmail = await client.query<UserRow>("select * from users where email = $1 for update", [input.email]);
      let user = byEmail.rows[0];
      if (user && !user.email_verified_at) throw new UnauthorizedException("Vérifiez d'abord cette adresse e-mail.");
      if (user && user.status !== "active") throw new UnauthorizedException("Ce compte est suspendu.");
      if (!user) {
        if (!(await this.hasDeviceCapacity(client, input.deviceKey))) throw new DeviceAccountLimitError();
        const inserted = await client.query<UserRow>(
          "insert into users (email, email_verified_at, pseudo) values ($1, now(), $2) returning *",
          [input.email, input.pseudo],
        );
        user = inserted.rows[0]!;
        await client.query("insert into user_roles (user_id, role) values ($1, 'membre')", [user.id]);
      }
      await client.query("insert into auth_identities (user_id, provider, provider_id) values ($1, $2, $3)", [
        user.id,
        input.provider,
        input.providerId,
      ]);
      if (!byEmail.rows[0]) await this.upsertDevice(client, user.id, input.deviceKey, input.platform);
      return { user: await this.withRoles(client, user), knownDevice };
    });
  }

  async storeRefreshToken(input: {
    userId: string;
    deviceKey: string;
    platform: string;
    tokenHash: string;
    familyId: string;
    expiresAt: Date;
    deviceName?: string;
  }): Promise<number> {
    return this.transaction(async (client) => {
      const device = await this.upsertDevice(
        client,
        input.userId,
        input.deviceKey,
        input.platform,
        input.deviceName,
      );
      await client.query(
        "insert into refresh_tokens (user_id, device_id, token_hash, family_id, expires_at) values ($1, $2, $3, $4, $5)",
        [input.userId, device.id, input.tokenHash, input.familyId, input.expiresAt],
      );
      return device.authVersion;
    });
  }

  async rotateRefreshToken(input: {
    tokenHash: string;
    deviceKey: string;
    nextTokenHash: string;
    nextExpiresAt: Date;
    now: Date;
  }): Promise<AuthUser | null> {
    return this.transaction(async (client) => {
      const result = await client.query<
        UserRow & {
          token_id: string;
          family_id: string;
          token_expires_at: Date;
          revoked_at: Date | null;
          replaced_by: string | null;
          device_key: string;
          device_revoked_at: Date | null;
        }
      >(
        `select u.*, rt.id as token_id, rt.family_id, rt.expires_at as token_expires_at,
                rt.revoked_at, rt.replaced_by, d.device_key, d.revoked_at as device_revoked_at
         from refresh_tokens rt
         join users u on u.id = rt.user_id
         join devices d on d.id = rt.device_id
         where rt.token_hash = $1
         for update of rt`,
        [input.tokenHash],
      );
      const row = result.rows[0];
      if (!row) return null;
      if (row.revoked_at || row.replaced_by) {
        await client.query("update refresh_tokens set revoked_at = coalesce(revoked_at, now()) where family_id = $1", [
          row.family_id,
        ]);
        return null;
      }
      if (
        row.token_expires_at.getTime() <= input.now.getTime() ||
        row.device_key !== input.deviceKey ||
        row.device_revoked_at !== null ||
        row.status !== "active"
      ) {
        await client.query("update refresh_tokens set revoked_at = now() where family_id = $1 and revoked_at is null", [
          row.family_id,
        ]);
        return null;
      }
      const next = await client.query<{ id: string }>(
        `insert into refresh_tokens (user_id, device_id, token_hash, family_id, expires_at)
         select user_id, device_id, $2, family_id, $3 from refresh_tokens where id = $1 returning id`,
        [row.token_id, input.nextTokenHash, input.nextExpiresAt],
      );
      await client.query("update refresh_tokens set revoked_at = now(), replaced_by = $2 where id = $1", [
        row.token_id,
        next.rows[0]!.id,
      ]);
      return this.withRoles(client, row);
    });
  }

  async revokeRefreshToken(tokenHash: string): Promise<void> {
    await this.pool.query("update refresh_tokens set revoked_at = now() where token_hash = $1 and revoked_at is null", [
      tokenHash,
    ]);
  }

  async firstDeviceKey(userId: string): Promise<string | null> {
    const result = await this.pool.query<{ device_key: string }>(
      "select device_key from devices where user_id = $1 and revoked_at is null order by first_seen_at limit 1",
      [userId],
    );
    return result.rows[0]?.device_key ?? null;
  }

  async hasKnownDevice(userId: string, deviceKey: string): Promise<boolean> {
    const result = await this.pool.query(
      "select 1 from devices where user_id = $1 and device_key = $2 and revoked_at is null",
      [userId, deviceKey],
    );
    return result.rows.length > 0;
  }

  async deviceVersion(userId: string, deviceKey: string): Promise<number | null> {
    const result = await this.pool.query<{ auth_version: number }>(
      "select auth_version from devices where user_id = $1 and device_key = $2 and revoked_at is null",
      [userId, deviceKey],
    );
    return result.rows[0]?.auth_version ?? null;
  }

  async listDevices(userId: string, currentDeviceKey: string): Promise<AuthDevice[]> {
    const result = await this.pool.query<{
      id: string;
      device_name: string;
      platform: string;
      first_seen_at: Date;
      last_seen_at: Date;
      device_key: string;
    }>(
      `select id, device_name, platform, first_seen_at, last_seen_at, device_key
       from devices where user_id = $1 and revoked_at is null order by last_seen_at desc`,
      [userId],
    );
    return result.rows.map((row) => ({
      id: row.id,
      name: row.device_name,
      platform: row.platform,
      firstSeenAt: row.first_seen_at,
      lastSeenAt: row.last_seen_at,
      current: row.device_key === currentDeviceKey,
    }));
  }

  async revokeDevices(userId: string, deviceId: string | null, currentDeviceKey: string): Promise<number> {
    return this.transaction(async (client) => {
      const result = await client.query<{ id: string }>(
        `update devices set revoked_at = now(), auth_version = auth_version + 1
         where user_id = $1 and revoked_at is null and device_key <> $3
           and ($2::uuid is null or id = $2)
         returning id`,
        [userId, deviceId, currentDeviceKey],
      );
      for (const device of result.rows) {
        await client.query("update refresh_tokens set revoked_at = coalesce(revoked_at, now()) where device_id = $1", [
          device.id,
        ]);
      }
      return result.rows.length;
    });
  }

  async createLoginChallenge(input: {
    userId: string;
    codeHash: string;
    challengeId: string;
    deviceKey: string;
    platform: string;
    deviceName: string;
  }): Promise<void> {
    await this.pool.query(
      "update email_codes set consumed_at = now() where user_id = $1 and purpose = 'login_2fa' and consumed_at is null",
      [input.userId],
    );
    await this.pool.query(
      `insert into email_codes (user_id, code_hash, purpose, expires_at, challenge_id, device_key, device_platform, device_name)
       values ($1, $2, 'login_2fa', now() + interval '15 minutes', $3, $4, $5, $6)`,
      [input.userId, input.codeHash, input.challengeId, input.deviceKey, input.platform, input.deviceName],
    );
  }

  async consumeLoginChallenge(
    challengeId: string,
    codeHash: string,
    now: Date,
  ): Promise<{ user: AuthUser; deviceKey: string; platform: string; deviceName: string } | null> {
    return this.transaction(async (client) => {
      const result = await client.query<
        UserRow & {
          code_id: string;
          code_hash: string;
          expires_at: Date;
          attempts: number;
          consumed_at: Date | null;
          device_key: string;
          device_platform: string;
          device_name: string;
        }
      >(
        `select u.*, c.id as code_id, c.code_hash, c.expires_at, c.attempts, c.consumed_at,
                c.device_key, c.device_platform, c.device_name
         from email_codes c join users u on u.id = c.user_id
         where c.challenge_id = $1 and c.purpose = 'login_2fa'
         for update of c, u`,
        [challengeId],
      );
      const row = result.rows[0];
      if (!row || row.consumed_at || row.attempts >= 5 || row.expires_at.getTime() <= now.getTime()) return null;
      const expected = Buffer.from(row.code_hash, "hex");
      const received = Buffer.from(codeHash, "hex");
      if (expected.length !== received.length || !timingSafeEqual(expected, received)) {
        await client.query("update email_codes set attempts = attempts + 1 where id = $1", [row.code_id]);
        return null;
      }
      if (row.status !== "active" || !row.email_verified_at) return null;
      await client.query("update email_codes set consumed_at = now() where id = $1", [row.code_id]);
      return {
        user: await this.withRoles(client, row),
        deviceKey: row.device_key,
        platform: row.device_platform,
        deviceName: row.device_name,
      };
    });
  }

  async linkedProviders(userId: string): Promise<IdentityProvider[]> {
    const result = await this.pool.query<{ provider: IdentityProvider }>(
      "select provider from auth_identities where user_id = $1 order by provider",
      [userId],
    );
    return result.rows.map((row) => row.provider);
  }

  async linkIdentity(userId: string, provider: IdentityProvider, providerId: string): Promise<boolean> {
    const result = await this.pool.query(
      "insert into auth_identities (user_id, provider, provider_id) values ($1, $2, $3) on conflict (user_id, provider) do nothing",
      [userId, provider, providerId],
    );
    return (result.rowCount ?? 0) > 0;
  }

  async unlinkIdentity(userId: string, provider: IdentityProvider): Promise<boolean> {
    return this.transaction(async (client) => {
      const result = await client.query<{ password_hash: string; identity_count: string }>(
        `select u.password_hash,
          (select count(*)::text from auth_identities where user_id = u.id) as identity_count
         from users u where u.id = $1 for update`,
        [userId],
      );
      const user = result.rows[0];
      if (!user || (!user.password_hash && Number(user.identity_count) <= 1)) return false;
      const deleted = await client.query("delete from auth_identities where user_id = $1 and provider = $2", [
        userId,
        provider,
      ]);
      return (deleted.rowCount ?? 0) > 0;
    });
  }

  async setPhone(userId: string, phone: string | null): Promise<void> {
    await this.pool.query("update users set phone = $2 where id = $1 and status = 'active'", [userId, phone]);
  }

  async setPassword(userId: string, passwordHash: string): Promise<void> {
    await this.transaction(async (client) => {
      await client.query("update users set password_hash = $2 where id = $1 and status = 'active'", [userId, passwordHash]);
      await client.query(
        "update devices set revoked_at = now(), auth_version = auth_version + 1 where user_id = $1 and revoked_at is null",
        [userId],
      );
      await client.query("update refresh_tokens set revoked_at = coalesce(revoked_at, now()) where user_id = $1", [userId]);
    });
  }

  async setTwoFactor(userId: string, enabled: boolean): Promise<boolean> {
    const result = await this.pool.query(
      `update users set two_factor_enabled = $2
       where id = $1 and status = 'active'
         and ($2 or not exists (
           select 1 from user_roles where user_id = $1 and role in ('createur_verifie', 'regie', 'admin')
         ))`,
      [userId, enabled],
    );
    return (result.rowCount ?? 0) > 0;
  }

  async createEmailChangeCode(userId: string, targetEmail: string, codeHash: string): Promise<void> {
    await this.transaction(async (client) => {
      await client.query(
        "update email_codes set consumed_at = now() where user_id = $1 and purpose = 'email_change' and consumed_at is null",
        [userId],
      );
      await client.query(
        `insert into email_codes (user_id, code_hash, purpose, expires_at, target_email)
         values ($1, $2, 'email_change', now() + interval '15 minutes', $3)`,
        [userId, codeHash, targetEmail],
      );
    });
  }

  async consumeEmailChange(userId: string, codeHash: string, now: Date): Promise<string | null> {
    return this.transaction(async (client) => {
      const result = await client.query<{
        id: string;
        code_hash: string;
        expires_at: Date;
        attempts: number;
        consumed_at: Date | null;
        target_email: string;
      }>(
        `select id, code_hash, expires_at, attempts, consumed_at, target_email
         from email_codes where user_id = $1 and purpose = 'email_change'
         order by created_at desc limit 1 for update`,
        [userId],
      );
      const row = result.rows[0];
      if (!row || row.consumed_at || row.attempts >= 5 || row.expires_at <= now) return null;
      const expected = Buffer.from(row.code_hash, "hex");
      const received = Buffer.from(codeHash, "hex");
      if (expected.length !== received.length || !timingSafeEqual(expected, received)) {
        await client.query("update email_codes set attempts = attempts + 1 where id = $1", [row.id]);
        return null;
      }
      await client.query("update email_codes set consumed_at = now() where id = $1", [row.id]);
      await client.query("update users set email = $2, email_verified_at = now() where id = $1", [userId, row.target_email]);
      return row.target_email;
    });
  }

  async createSecurityCode(userId: string, purpose: "security_confirmation" | "account_delete", codeHash: string): Promise<void> {
    await this.createEmailCode(userId, purpose, codeHash);
  }

  async consumeSecurityCode(
    userId: string,
    purpose: "security_confirmation" | "account_delete",
    codeHash: string,
    now: Date,
  ): Promise<boolean> {
    return this.transaction(async (client) => {
      const result = await client.query<{
        id: string;
        code_hash: string;
        expires_at: Date;
        attempts: number;
        consumed_at: Date | null;
      }>(
        `select id, code_hash, expires_at, attempts, consumed_at
         from email_codes where user_id = $1 and purpose = $2
         order by created_at desc limit 1 for update`,
        [userId, purpose],
      );
      const row = result.rows[0];
      if (!row || row.consumed_at || row.attempts >= 5 || row.expires_at <= now) return false;
      const expected = Buffer.from(row.code_hash, "hex");
      const received = Buffer.from(codeHash, "hex");
      if (expected.length !== received.length || !timingSafeEqual(expected, received)) {
        await client.query("update email_codes set attempts = attempts + 1 where id = $1", [row.id]);
        return false;
      }
      await client.query("update email_codes set consumed_at = now() where id = $1", [row.id]);
      return true;
    });
  }

  async beginAccountDeletion(userId: string): Promise<void> {
    await this.transaction(async (client) => {
      await client.query(
        "update users set status = 'deletion_pending', deletion_requested_at = now() where id = $1 and status = 'active'",
        [userId],
      );
      await client.query(
        "update devices set revoked_at = now(), auth_version = auth_version + 1 where user_id = $1 and revoked_at is null",
        [userId],
      );
      await client.query("update refresh_tokens set revoked_at = coalesce(revoked_at, now()) where user_id = $1", [userId]);
    });
  }

  async restoreAccount(userId: string, now: Date): Promise<boolean> {
    const result = await this.pool.query(
      `update users set status = 'active', deletion_requested_at = null
       where id = $1 and status = 'deletion_pending'
         and deletion_requested_at > $2::timestamptz - interval '30 days'`,
      [userId, now],
    );
    return (result.rowCount ?? 0) > 0;
  }

  async finalizeExpiredDeletions(now: Date): Promise<number> {
    return this.transaction(async (client) => {
      const expired = await client.query<{ id: string }>(
        `select id from users
         where status = 'deletion_pending' and deletion_requested_at <= $1::timestamptz - interval '30 days'
         for update`,
        [now],
      );
      for (const { id } of expired.rows) {
        await client.query("delete from refresh_tokens where user_id = $1", [id]);
        await client.query("delete from email_codes where user_id = $1", [id]);
        await client.query("delete from devices where user_id = $1", [id]);
        await client.query("delete from auth_identities where user_id = $1", [id]);
        await client.query("delete from creator_verification_requests where user_id = $1", [id]);
        await client.query("delete from security_alerts where user_id = $1", [id]);
        await client.query("delete from user_roles where user_id = $1", [id]);
        await client.query(
          `update users set
             email = 'deleted+' || replace(id::text, '-', '') || '@deleted.invalid',
             email_verified_at = null,
             password_hash = '',
             pseudo = 'deleted_' || replace(id::text, '-', ''),
             phone = null,
             status = 'deleted',
             two_factor_enabled = false,
             deletion_requested_at = null
           where id = $1`,
          [id],
        );
      }
      return expired.rows.length;
    });
  }

  async recordNewDeviceAlert(userId: string, deviceKey: string, deviceName: string): Promise<void> {
    await this.pool.query(
      "insert into security_alerts (user_id, device_key, device_name) values ($1, $2, $3)",
      [userId, deviceKey, deviceName],
    );
  }

  async securityAlerts(userId: string): Promise<Array<{ id: string; deviceName: string; createdAt: Date }>> {
    const result = await this.pool.query<{ id: string; device_name: string; created_at: Date }>(
      "select id, device_name, created_at from security_alerts where user_id = $1 and handled_at is null order by created_at desc",
      [userId],
    );
    return result.rows.map((row) => ({ id: row.id, deviceName: row.device_name, createdAt: row.created_at }));
  }

  async handleSecurityAlert(userId: string, alertId: string): Promise<string | null> {
    return this.transaction(async (client) => {
      const result = await client.query<{ device_key: string }>(
        `update security_alerts set handled_at = now()
         where id = $1 and user_id = $2 and handled_at is null returning device_key`,
        [alertId, userId],
      );
      if (!result.rows[0]) return null;
      await client.query(
        `update devices set revoked_at = now(), auth_version = auth_version + 1
         where user_id = $1 and device_key = $2 and revoked_at is null`,
        [userId, result.rows[0].device_key],
      );
      await client.query(
        `update refresh_tokens set revoked_at = coalesce(revoked_at, now())
         where user_id = $1 and device_id in (
           select id from devices where user_id = $1 and device_key = $2
         )`,
        [userId, result.rows[0].device_key],
      );
      return result.rows[0].device_key;
    });
  }

  async requestCreatorVerification(input: {
    userId: string;
    socialLinks: string[];
    followerCount: number;
    presentation: string;
  }): Promise<{ id: string; status: string }> {
    const result = await this.pool.query<{ id: string; status: string }>(
      `insert into creator_verification_requests (user_id, social_links, follower_count, presentation)
       select $1, $2, $3, $4
       where not exists (
         select 1 from user_roles where user_id = $1 and role = 'createur_verifie'
       )
       and not exists (
         select 1 from creator_verification_requests where user_id = $1 and status = 'pending'
       )
       returning id, status`,
      [input.userId, input.socialLinks, input.followerCount, input.presentation],
    );
    if (!result.rows[0]) throw new ConflictException("Une demande est déjà en cours ou le compte est déjà vérifié.");
    return result.rows[0];
  }

  async creatorVerificationState(userId: string): Promise<{
    status: "pending" | "verified" | "refused" | "none";
    refusalReason: string | null;
  }> {
    const result = await this.pool.query<{ status: "pending" | "verified" | "refused"; refusal_reason: string | null }>(
      `select status, refusal_reason from creator_verification_requests
       where user_id = $1 order by created_at desc limit 1`,
      [userId],
    );
    return result.rows[0]
      ? { status: result.rows[0].status, refusalReason: result.rows[0].refusal_reason }
      : { status: "none", refusalReason: null };
  }

  async decideCreatorVerification(
    requestId: string,
    adminId: string,
    decision: "verified" | "refused",
    refusalReason: string | null,
  ): Promise<string | null> {
    return this.transaction(async (client) => {
      const result = await client.query<{ user_id: string }>(
        `update creator_verification_requests
         set status = $3, refusal_reason = $4, reviewed_at = now(), reviewed_by = $2
         where id = $1 and status = 'pending' returning user_id`,
        [requestId, adminId, decision, refusalReason],
      );
      const userId = result.rows[0]?.user_id;
      if (!userId) return null;
      if (decision === "verified") {
        await client.query(
          "insert into user_roles (user_id, role) values ($1, 'createur_verifie') on conflict do nothing",
          [userId],
        );
        await client.query("update users set two_factor_enabled = true where id = $1", [userId]);
      }
      return userId;
    });
  }

  async recordSecurityAction(userId: string, action: string, deviceKey: string): Promise<void> {
    await this.pool.query("insert into security_audit (user_id, action, device_key) values ($1, $2, $3)", [
      userId,
      action,
      deviceKey,
    ]);
  }

  private async upsertDevice(
    client: PoolClient,
    userId: string,
    deviceKey: string,
    platform: string,
    deviceName = "Appareil",
  ): Promise<{ id: string; authVersion: number }> {
    const result = await client.query<{ id: string; auth_version: number }>(
      `insert into devices (user_id, device_key, platform, device_name) values ($1, $2, $3, $4)
       on conflict (user_id, device_key)
       do update set platform = excluded.platform, device_name = excluded.device_name,
                     last_seen_at = now(), revoked_at = null
       returning id, auth_version`,
      [userId, deviceKey, platform, deviceName],
    );
    return { id: result.rows[0]!.id, authVersion: result.rows[0]!.auth_version };
  }

  private async lockDevice(client: PoolClient, deviceKey: string): Promise<void> {
    await client.query("select pg_advisory_xact_lock(hashtextextended($1, 0))", [deviceKey]);
  }

  private async hasDeviceCapacity(client: PoolClient, deviceKey: string): Promise<boolean> {
    const count = await client.query<{ count: string }>(
      `select count(distinct u.id)::text as count
       from users u join devices d on d.user_id = u.id
       where d.device_key = $1 and u.created_at >= now() - interval '30 days'`,
      [deviceKey],
    );
    return hasAccountCapacity(Number(count.rows[0]?.count ?? 0));
  }

  private async withRoles(pool: Pool | PoolClient, user: UserRow): Promise<AuthUser> {
    const result = await pool.query<{ role: AuthRole }>("select role from user_roles where user_id = $1 order by role", [
      user.id,
    ]);
    return {
      id: user.id,
      email: user.email,
      emailVerifiedAt: user.email_verified_at,
      passwordHash: user.password_hash,
      pseudo: user.pseudo,
      phone: user.phone,
      status: user.status,
      createdAt: user.created_at,
      roles: result.rows.map((row) => row.role),
      twoFactorEnabled: user.two_factor_enabled,
    };
  }

  private async transaction<T>(work: (client: PoolClient) => Promise<T>): Promise<T> {
    const client = await this.pool.connect();
    try {
      await client.query("begin");
      const result = await work(client);
      await client.query("commit");
      return result;
    } catch (error) {
      await client.query("rollback");
      throw error;
    } finally {
      client.release();
    }
  }
}
