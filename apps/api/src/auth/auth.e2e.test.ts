import "reflect-metadata";
import type { INestApplication } from "@nestjs/common";
import { Test } from "@nestjs/testing";
import assert from "node:assert/strict";
import { randomBytes } from "node:crypto";
import type { AddressInfo } from "node:net";
import { after, before, beforeEach, describe, it } from "node:test";
import pg from "pg";
import { io, type Socket } from "socket.io-client";
import { SignJWT } from "jose";
import { AppModule, configureApp } from "../app.module.ts";
import type { AppConfig } from "../config.ts";
import { createPool, migrate } from "../db/database.ts";
import { AuthRateLimitGuard } from "./auth.guards.ts";
import { AuthRepository, type EmailCodePurpose } from "./auth.repository.ts";
import { IDENTITY_VERIFIER, type IdentityVerifier, type VerifiedIdentity } from "./identity-verifier.ts";
import { MAILER, type Mailer } from "./mailer.ts";

const databaseUrl = process.env.DATABASE_URL_TEST;
const jwtSecret = "arene-auth-e2e-secret-0123456789abcdef";
const dayMs = 24 * 60 * 60 * 1000;

class TestMailer implements Mailer {
  private readonly codes = new Map<string, Partial<Record<EmailCodePurpose, string>>>();

  async sendCode(email: string, code: string, purpose: EmailCodePurpose): Promise<void> {
    const sent = this.codes.get(email) ?? {};
    sent[purpose] = code;
    this.codes.set(email, sent);
  }

  latest(email: string, purpose: EmailCodePurpose): string {
    const code = this.codes.get(email)?.[purpose];
    assert.ok(code, `aucun code de ${purpose} envoyé à ${email}`);
    return code;
  }
}

class TestIdentityVerifier implements IdentityVerifier {
  async verifyGoogle(token: string): Promise<VerifiedIdentity> {
    assert.equal(token, "google-valid");
    return {
      provider: "google",
      providerId: "google-account-1",
      email: "google@example.com",
      emailVerified: true,
      displayName: "Afi Google",
    };
  }

  async verifyFacebook(token: string): Promise<VerifiedIdentity> {
    assert.equal(token, "facebook-valid");
    return {
      provider: "facebook",
      providerId: "facebook-account-1",
      email: "facebook@example.com",
      emailVerified: true,
      displayName: "Bio Facebook",
    };
  }
}

describe(
  "comptes, sessions et identité de bataille contre PostgreSQL",
  { skip: databaseUrl ? false : "DATABASE_URL_TEST absent" },
  () => {
    const schema = `auth_test_${randomBytes(4).toString("hex")}`;
    const admin = new pg.Pool({ connectionString: databaseUrl });
    const db = createPool({ databaseUrl: databaseUrl ?? "", databaseSchema: schema });
    const mailer = new TestMailer();
    let app: INestApplication;
    let repository: AuthRepository;
    let url = "";
    let accessForRegie = "";
    const sockets: Socket[] = [];

    before(async () => {
      await admin.query(`create schema ${schema}`);
      await migrate(db);
      const config: AppConfig = {
        port: 0,
        databaseUrl: databaseUrl ?? "",
        databaseSchema: schema,
        regieToken: "disabled-in-tests",
        devIdentity: false,
        tickMs: 0,
        nodeEnv: "test",
        jwtSecret,
        googleClientIds: ["google-client-id"],
        facebookAppId: "facebook-app-id",
        facebookAppSecret: "facebook-app-secret",
        paymentMode: "sandbox",
        fedapaySecretKey: "",
        fedapayWebhookSecret: "",
        kkiapayPrivateKey: "",
        kkiapaySecret: "",
        kkiapayWebhookSecret: "",
      };
      const moduleRef = await Test.createTestingModule({
        imports: [AppModule.register(config)],
      })
        .overrideProvider(MAILER)
        .useValue(mailer)
        .overrideProvider(IDENTITY_VERIFIER)
        .useValue(new TestIdentityVerifier())
        .compile();
      app = moduleRef.createNestApplication({ logger: false });
      configureApp(app);
      await app.listen(0);
      url = `http://localhost:${(app.getHttpServer().address() as AddressInfo).port}`;
      repository = app.get(AuthRepository);
      const regieUser = await db.query<{ id: string }>(
        "insert into users (email, email_verified_at, pseudo) values ('regie@example.test', now(), 'AuthRegieE2e') returning id",
      );
      const regieUserId = regieUser.rows[0]!.id;
      await db.query("insert into user_roles (user_id, role) values ($1, 'regie')", [regieUserId]);
      await db.query("insert into devices (user_id, device_key, platform) values ($1, 'regie-device', 'web')", [
        regieUserId,
      ]);
      accessForRegie = await new SignJWT({
        roles: ["regie"],
        deviceId: "regie-device",
        deviceVersion: 0,
        accountVerified: true,
        accountCreatedAt: new Date(Date.now() - 10 * dayMs).toISOString(),
      })
        .setProtectedHeader({ alg: "HS256" })
        .setSubject(regieUserId)
        .setIssuedAt()
        .setExpirationTime("1h")
        .sign(new TextEncoder().encode(jwtSecret));
    });

    beforeEach(() => app.get(AuthRateLimitGuard).reset());

    after(async () => {
      for (const socket of sockets) socket.disconnect();
      await app?.close();
      await db.end();
      await admin.query(`drop schema ${schema} cascade`);
      await admin.end();
    });

    async function request(path: string, body?: unknown, token?: string, method = "POST"): Promise<Response> {
      const headers: Record<string, string> = { "content-type": "application/json" };
      if (token) headers.authorization = `Bearer ${token}`;
      return fetch(url + path, { method, headers, body: body === undefined ? undefined : JSON.stringify(body) });
    }

    async function expectStatus(response: Promise<Response>, status: number): Promise<Response> {
      const result = await response;
      assert.equal(result.status, status, `${result.status} ${await result.clone().text()}`);
      return result;
    }

    function deviceKeyFor(email: string): string {
      return `device-${Buffer.from(email).toString("hex").slice(0, 24)}`;
    }

    async function register(
      email: string,
      pseudo: string,
      deviceKey = deviceKeyFor(email),
      phone?: string,
    ): Promise<void> {
      await expectStatus(
        request("/auth/inscription", { email, password: "password-123", pseudo, deviceKey, phone }),
        202,
      );
    }

    async function verify(email: string, purpose: EmailCodePurpose = "verification") {
      const code = mailer.latest(email, purpose);
      const response = await expectStatus(request("/auth/verification", { email, code }), 201);
      return (await response.json()) as {
        accessToken: string;
        refreshToken: string;
        expiresIn: number;
      };
    }

    async function regie(path: string, body: unknown): Promise<Response> {
      return request(path, body, accessForRegie);
    }

    async function connect(token?: string): Promise<Socket> {
      const socket = io(url, { auth: token ? { token } : {}, transports: ["websocket"] });
      sockets.push(socket);
      await new Promise<void>((resolve, reject) => socket.once("connect", resolve).once("connect_error", reject));
      return socket;
    }

    const send = (socket: Socket, event: string, body: unknown) => socket.timeout(2000).emitWithAck(event, body);

    it("inscription, code, vérification, connexion puis consultation de /moi", async () => {
      await register("Afi@Example.com", "Afi_One", undefined, "+22990123456");
      const verified = await verify("afi@example.com");
      assert.equal(verified.expiresIn, 900);

      const loginResponse = await expectStatus(
        request("/auth/connexion", {
          identifier: "AFI@example.com",
          password: "password-123",
          deviceKey: deviceKeyFor("afi@example.com"),
        }),
        201,
      );
      const login = (await loginResponse.json()) as { accessToken: string; refreshToken: string };
      const me = await expectStatus(request("/moi", undefined, login.accessToken, "GET"), 200);
      const currentUser = (await me.json()) as { email: string; pseudo: string; phone: string; roles: string[] };
      assert.deepEqual(
        { email: currentUser.email, pseudo: currentUser.pseudo, phone: currentUser.phone, roles: currentUser.roles },
        { email: "afi@example.com", pseudo: "Afi_One", phone: "+22990123456", roles: ["membre"] },
      );
      assert.equal(typeof verified.refreshToken, "string");
      await expectStatus(request("/auth/deconnexion", { refreshToken: login.refreshToken }), 204);
      await expectStatus(
        request("/auth/renouveler", { refreshToken: login.refreshToken, deviceKey: deviceKeyFor("afi@example.com") }),
        401,
      );
    });

    it("refuse un e-mail ou un pseudo déjà utilisé sans tenir compte de la casse", async () => {
      await register("double@example.com", "UniquePseudo");
      await expectStatus(
        request("/auth/inscription", {
          email: "DOUBLE@example.com",
          password: "password-123",
          pseudo: "OtherPseudo",
          deviceKey: "device-key-other",
        }),
        409,
      );
      await expectStatus(
        request("/auth/inscription", {
          email: "other@example.com",
          password: "password-123",
          pseudo: "uniquepseudo",
          deviceKey: "device-key-other",
        }),
        409,
      );
    });

    it("refuse une adresse e-mail jetable", async () => {
      await expectStatus(
        request("/auth/inscription", {
          email: "personne@yopmail.com",
          password: "password-123",
          pseudo: "TempMailUser",
          deviceKey: "device-key-temp",
        }),
        400,
      );
    });

    it("renvoie une erreur de validation en français", async () => {
      const response = await expectStatus(
        request("/auth/inscription", {
          email: "invalide",
          password: "password-123",
          pseudo: "FrenchError",
          deviceKey: "device-key-invalid",
        }),
        400,
      );
      assert.match(await response.text(), /Les données envoyées sont invalides/u);
    });

    it("refuse un jeton d'accès après suspension du compte", async () => {
      const email = "suspended@example.com";
      await register(email, "SuspendedUser");
      const tokens = await verify(email);
      await db.query("update users set status = 'suspended' where email = $1", [email]);
      await expectStatus(request("/moi", undefined, tokens.accessToken, "GET"), 401);
    });

    it("révoque immédiatement le jeton et le renouvellement d'un appareil déconnecté", async () => {
      const email = "devices@example.com";
      await register(email, "DevicesUser");
      const firstSession = await verify(email);
      const secondResponse = await expectStatus(
        request("/auth/connexion", {
          identifier: email,
          password: "password-123",
          deviceKey: "second-device-key-0001",
          platform: "android",
          deviceName: "Tecno Spark",
        }),
        201,
      );
      const secondSession = (await secondResponse.json()) as { accessToken: string; refreshToken: string };
      const overviewResponse = await expectStatus(
        request("/moi/securite", undefined, firstSession.accessToken, "GET"),
        200,
      );
      const overview = (await overviewResponse.json()) as {
        devices: Array<{ id: string; name: string; current: boolean }>;
      };
      const secondDevice = overview.devices.find((device) => device.name === "Tecno Spark");
      assert.ok(secondDevice && !secondDevice.current);
      await expectStatus(
        request(`/moi/securite/appareils/${secondDevice.id}`, {}, firstSession.accessToken, "DELETE"),
        204,
      );
      await expectStatus(request("/moi", undefined, secondSession.accessToken, "GET"), 401);
      await expectStatus(
        request("/auth/renouveler", {
          refreshToken: secondSession.refreshToken,
          deviceKey: "second-device-key-0001",
        }),
        401,
      );
    });

    it("exige un code sur un nouvel appareil pour un créateur vérifié", async () => {
      const email = "creator-2fa@example.com";
      await register(email, "CreatorTwoFactor");
      await verify(email);
      await db.query(
        "insert into user_roles (user_id, role) select id, 'createur_verifie' from users where email = $1",
        [email],
      );
      const challengeResponse = await expectStatus(
        request("/auth/connexion", {
          identifier: email,
          password: "password-123",
          deviceKey: "new-creator-device-001",
          platform: "android",
          deviceName: "Tecno Camon",
        }),
        201,
      );
      const challenge = (await challengeResponse.json()) as {
        requiresTwoFactor: boolean;
        challengeId: string;
        emailMasked: string;
      };
      assert.equal(challenge.requiresTwoFactor, true);
      assert.match(challenge.emailMasked, /@example\.com$/u);
      const sessionResponse = await expectStatus(
        request("/auth/connexion/verification", {
          challengeId: challenge.challengeId,
          code: mailer.latest(email, "login_2fa"),
        }),
        201,
      );
      const session = (await sessionResponse.json()) as { accessToken: string };
      await expectStatus(request("/moi", undefined, session.accessToken, "GET"), 200);
      const alertsResponse = await expectStatus(
        request("/moi/securite/alertes", undefined, session.accessToken, "GET"),
        200,
      );
      assert.equal(((await alertsResponse.json()) as Array<{ deviceName: string }>)[0]?.deviceName, "Tecno Camon");
    });

    it("refuse de délier le dernier fournisseur de connexion", async () => {
      const login = await expectStatus(
        request("/auth/facebook", { token: "facebook-valid", deviceKey: "facebook-device-key" }),
        201,
      );
      const tokens = (await login.json()) as { accessToken: string };
      const email = "facebook@example.com";
      await expectStatus(request("/moi/securite/confirmation-code", {}, tokens.accessToken), 202);
      const response = await expectStatus(
        request(
          "/moi/securite/comptes-lies/facebook",
          { confirmationCode: mailer.latest(email, "security_confirmation") },
          tokens.accessToken,
          "DELETE",
        ),
        409,
      );
      assert.match(await response.text(), /au moins un moyen/u);
    });

    it("change l'adresse uniquement après confirmation par code envoyé à la nouvelle adresse", async () => {
      const email = "email-change@example.com";
      await register(email, "EmailChangeUser");
      const session = await verify(email);
      await expectStatus(
        request(
          "/moi/securite/email/demander",
          { email: "nouvelle-adresse@example.com", password: "password-123" },
          session.accessToken,
        ),
        202,
      );
      await expectStatus(
        request(
          "/moi/securite/email/confirmer",
          { code: mailer.latest("nouvelle-adresse@example.com", "email_change") },
          session.accessToken,
        ),
        204,
      );
      const me = await expectStatus(request("/moi", undefined, session.accessToken, "GET"), 200);
      assert.equal(((await me.json()) as { email: string }).email, "nouvelle-adresse@example.com");
    });

    it("réserve la décision de vérification du créateur à un administrateur", async () => {
      const email = "verification-request@example.com";
      await register(email, "VerificationReq");
      const session = await verify(email);
      const requestResponse = await expectStatus(
        request(
          "/moi/securite/verification-createur",
          {
            socialLinks: ["https://example.com/creator"],
            followerCount: 12000,
            presentation: "Créatrice de musique et de danse.",
          },
          session.accessToken,
        ),
        201,
      );
      const verification = (await requestResponse.json()) as { id: string };
      await expectStatus(
        regie(`/admin/createurs/verifications/${verification.id}/decision`, { decision: "verified" }),
        401,
      );

      const admin = await db.query<{ id: string }>(
        "insert into users (email, email_verified_at, pseudo) values ('security-admin@example.test', now(), 'SecurityAdmin') returning id",
      );
      const adminId = admin.rows[0]!.id;
      await db.query("insert into user_roles (user_id, role) values ($1, 'admin')", [adminId]);
      await db.query("insert into devices (user_id, device_key, platform) values ($1, 'security-admin-device', 'web')", [
        adminId,
      ]);
      const adminToken = await new SignJWT({ deviceId: "security-admin-device", deviceVersion: 0 })
        .setProtectedHeader({ alg: "HS256" })
        .setSubject(adminId)
        .setIssuedAt()
        .setExpirationTime("1h")
        .sign(new TextEncoder().encode(jwtSecret));
      await expectStatus(
        request(
          `/admin/createurs/verifications/${verification.id}/decision`,
          { decision: "verified" },
          adminToken,
        ),
        204,
      );
      const state = await expectStatus(
        request("/moi/securite/verification-createur", undefined, session.accessToken, "GET"),
        200,
      );
      assert.deepEqual(await state.json(), { status: "verified", refusalReason: null });
      const account = await db.query<{ two_factor_enabled: boolean }>(
        "select two_factor_enabled from users where email = $1",
        [email],
      );
      assert.equal(account.rows[0]?.two_factor_enabled, true);
    });

    it("désactive le compte tout de suite puis anonymise sans effacer les voix", async () => {
      const email = "delete-account@example.com";
      await register(email, "DeleteAccountUser");
      let tokens = await verify(email);
      const account = await db.query<{ id: string }>("select id from users where email = $1", [email]);
      const userId = account.rows[0]!.id;
      await db.query(
        "insert into battles (id, creator_a, creator_b, jurors, final_tier_min_supporters, status) values ('delete-account-battle', 'a', 'b', '{}', 1, 'ENDED')",
      );
      await db.query(
        "insert into votes (battle_id, round, user_id, device_id, side, cast_at) values ('delete-account-battle', 1, $1, 'delete-device', 'A', now())",
        [userId],
      );
      await expectStatus(
        request(
          "/moi/securite/compte",
          { pseudo: "DeleteAccountUser", password: "password-123" },
          tokens.accessToken,
          "DELETE",
        ),
        204,
      );
      await expectStatus(request("/moi", undefined, tokens.accessToken, "GET"), 401);
      await expectStatus(
        request("/auth/connexion", {
          identifier: email,
          password: "password-123",
          deviceKey: "restore-account-device",
        }),
        401,
      );

      const restored = await expectStatus(
        request("/auth/restaurer", {
          email,
          password: "password-123",
          deviceKey: "restore-account-device",
        }),
        201,
      );
      tokens = (await restored.json()) as typeof tokens;
      await expectStatus(request("/moi", undefined, tokens.accessToken, "GET"), 200);
      const restoreAudit = await db.query<{ action: string; device_key: string }>(
        "select action, device_key from security_audit where user_id = $1 and action = 'account_restored'",
        [userId],
      );
      assert.deepEqual(restoreAudit.rows, [
        { action: "account_restored", device_key: "restore-account-device" },
      ]);
      await expectStatus(
        request(
          "/moi/securite/compte",
          { pseudo: "DeleteAccountUser", password: "password-123" },
          tokens.accessToken,
          "DELETE",
        ),
        204,
      );
      await db.query(
        "update users set deletion_requested_at = now() - interval '31 days' where id = $1",
        [userId],
      );
      assert.equal(await repository.finalizeExpiredDeletions(new Date()), 1);
      const deleted = await db.query<{ email: string; status: string }>("select email, status from users where id = $1", [
        userId,
      ]);
      assert.equal(deleted.rows[0]?.status, "deleted");
      assert.match(deleted.rows[0]?.email ?? "", /@deleted\.invalid$/u);
      const votes = await db.query<{ count: string }>(
        "select count(*)::text as count from votes where battle_id = 'delete-account-battle' and user_id = $1",
        [userId],
      );
      assert.equal(votes.rows[0]?.count, "1");
    });

    it("bloque le code après cinq essais erronés", async () => {
      const email = "wrong-code@example.com";
      await register(email, "WrongCode");
      const actualCode = mailer.latest(email, "verification");
      const incorrectCode = actualCode === "000000" ? "000001" : "000000";
      for (let attempt = 0; attempt < 5; attempt++) {
        await expectStatus(request("/auth/verification", { email, code: incorrectCode }), 401);
      }
      const result = await db.query<{ attempts: number }>(
        `select attempts from email_codes c join users u on u.id = c.user_id
         where u.email = $1 and c.purpose = 'verification'`,
        [email],
      );
      assert.equal(result.rows[0]?.attempts, 5);
      await expectStatus(
        request("/auth/verification", { email, code: mailer.latest(email, "verification") }),
        401,
      );
    });

    it("impose quinze minutes d'attente après cinq mots de passe incorrects", async () => {
      const email = "locked@example.com";
      await register(email, "LockedUser");
      await verify(email);
      for (let attempt = 0; attempt < 5; attempt++) {
        await expectStatus(
          request("/auth/connexion", {
            identifier: email,
            password: "incorrect-123",
            deviceKey: deviceKeyFor(email),
          }),
          401,
        );
      }
      const locked = await expectStatus(
        request("/auth/connexion", { identifier: email, password: "password-123", deviceKey: deviceKeyFor(email) }),
        401,
      );
      assert.match(await locked.text(), /15 minutes/);
    });

    it("fait tourner le jeton et révoque toute la famille si un ancien jeton est réutilisé", async () => {
      const email = "rotation@example.com";
      await register(email, "RotateUser");
      const first = await verify(email);
      const rotated = await expectStatus(
        request("/auth/renouveler", { refreshToken: first.refreshToken, deviceKey: deviceKeyFor(email) }),
        201,
      );
      const second = (await rotated.json()) as { refreshToken: string };
      await expectStatus(
        request("/auth/renouveler", { refreshToken: first.refreshToken, deviceKey: deviceKeyFor(email) }),
        401,
      );
      await expectStatus(
        request("/auth/renouveler", { refreshToken: second.refreshToken, deviceKey: deviceKeyFor(email) }),
        401,
      );
      const family = await db.query<{ revoked: string }>(
        `select count(*)::text as revoked from refresh_tokens rt
         join users u on u.id = rt.user_id where u.email = $1 and rt.revoked_at is not null`,
        [email],
      );
      assert.equal(Number(family.rows[0]?.revoked), 2);
    });

    it("vérifie Google et Facebook par l'interface fournisseur simulée", async () => {
      const google = await expectStatus(
        request("/auth/google", { token: "google-valid", deviceKey: "device-social-123", platform: "android" }),
        201,
      );
      assert.ok((await google.json() as { accessToken?: string }).accessToken);
      const facebook = await expectStatus(
        request("/auth/facebook", { token: "facebook-valid", deviceKey: "device-social-123", platform: "android" }),
        201,
      );
      assert.ok((await facebook.json() as { accessToken?: string }).accessToken);
      const identities = await db.query<{ provider: string }>(
        "select provider from auth_identities order by provider",
      );
      assert.deepEqual(identities.rows.map((row) => row.provider), ["facebook", "google"]);
    });

    it("refuse la création d'un quatrième compte sur le même appareil en trente jours", async () => {
      for (let account = 1; account <= 3; account++) {
        await register(`device-${account}@example.com`, `DeviceUser${account}`, "same-device-key-0001");
      }
      await expectStatus(
        request("/auth/inscription", {
          email: "device-4@example.com",
          password: "password-123",
          pseudo: "DeviceUser4",
          deviceKey: "same-device-key-0001",
        }),
        409,
      );
    });

    it("réinitialise le mot de passe avec un code à usage unique", async () => {
      const email = "reset@example.com";
      await register(email, "ResetUser");
      await verify(email);
      await expectStatus(request("/auth/mot-de-passe-oublie", { email }), 202);
      await expectStatus(
        request("/auth/nouveau-mot-de-passe", {
          email,
          code: mailer.latest(email, "password_reset"),
          newPassword: "new-password-123",
        }),
        204,
      );
      await expectStatus(
        request("/auth/connexion", {
          identifier: email,
          password: "new-password-123",
          deviceKey: deviceKeyFor(email),
        }),
        201,
      );
    });

    it("refuse le vote sans jeton et accepte le vote avec un JWT de compte vérifié", async () => {
      const email = "voter@example.com";
      const deviceKey = "device-key-voter-001";
      await register(email, "VoterUser", deviceKey);
      await verify(email);
      await db.query("update users set created_at = now() - interval '10 days' where email = $1", [email]);
      const loginResponse = await expectStatus(
        request("/auth/connexion", { identifier: email, password: "password-123", deviceKey }),
        201,
      );
      const login = (await loginResponse.json()) as { accessToken: string };

      const battleResponse = await expectStatus(
        regie("/battles", {
          creatorA: "creator-a",
          creatorB: "creator-b",
          jurors: ["juror-a", "juror-b"],
          finalTierMinSupporters: 3,
        }),
        201,
      );
      const { id } = (await battleResponse.json()) as { id: string };
      for (const phase of ["preparation", "start", "rounds"]) {
        await expectStatus(regie(`/battles/${id}/${phase}`, {}), 204);
      }

      const anonymous = await connect();
      const authenticated = await connect(login.accessToken);
      await new Promise((resolve) => setTimeout(resolve, 25));
      const anonymousJoin = await send(anonymous, "battle:join", { battleId: id, lastSeq: 0 });
      const authenticatedJoin = await send(authenticated, "battle:join", { battleId: id, lastSeq: 0 });
      assert.deepEqual(anonymousJoin, authenticatedJoin);
      assert.deepEqual((anonymousJoin as { events: Array<{ type: string }> }).events.map((event) => event.type), [
        "BATTLE_STATUS_CHANGED",
        "BATTLE_STATUS_CHANGED",
        "ROUND_STARTED",
      ]);
      assert.deepEqual(
        await send(anonymous, "battle:vote", { battleId: id, side: "A" }),
        { accepted: false, reason: "NOT_AUTHENTICATED" },
      );

      for (const side of ["A", "B"]) {
        await expectStatus(regie(`/battles/${id}/performances`, { side }), 204);
        assert.deepEqual(
          await send(authenticated, "battle:watching", { battleId: id, side }),
          { ok: true },
        );
      }
      await expectStatus(regie(`/battles/${id}/vote/open`, {}), 204);
      assert.deepEqual(await send(authenticated, "battle:vote", { battleId: id, side: "B" }), { accepted: true });
    });

    it("limite les routes d'authentification à dix requêtes par minute par adresse", async () => {
      const guard = app.get(AuthRateLimitGuard);
      const context = {
        switchToHttp: () => ({ getRequest: () => ({ ip: "192.0.2.10" }) }),
      } as never;
      for (let count = 0; count < 10; count++) assert.equal(guard.canActivate(context), true);
      await assert.rejects(async () => guard.canActivate(context), { status: 429 });
    });
  },
);
