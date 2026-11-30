import "reflect-metadata";
import type { ArenaEvent, Side } from "@arene/contracts";
import type { INestApplication } from "@nestjs/common";
import { Test } from "@nestjs/testing";
import assert from "node:assert/strict";
import { createHmac, randomBytes } from "node:crypto";
import { SignJWT } from "jose";
import type { AddressInfo } from "node:net";
import { after, before, describe, it } from "node:test";
import pg from "pg";
import { io, type Socket } from "socket.io-client";
import { AppModule, configureApp } from "../app.module.ts";
import type { AppConfig } from "../config.ts";
import { createPool, migrate } from "../db/database.ts";
import * as rules from "../battle/rules.ts";
import { BattlesService } from "../battle/battles.service.ts";

/**
 * Test bout-en-bout complet des tournois réels Arène (HTTP + Socket.IO + PostgreSQL + Mobile Money HMAC).
 *
 * Exécution locale :
 *   DATABASE_URL_TEST=postgres://arene:arene@localhost:5435/arene npm run test --workspace=apps/api
 * ou directement :
 *   DATABASE_URL_TEST=postgres://arene:arene@localhost:5435/arene node --test apps/api/dist/tournament/tournaments.e2e.test.js
 */
const databaseUrl = process.env.DATABASE_URL_TEST;
const JWT_SECRET = "arene-tournament-e2e-secret-0123456789";
const FEDAPAY_WEBHOOK_SECRET = "fedapay-e2e-webhook-secret";
const KKIAPAY_WEBHOOK_SECRET = "kkiapay-e2e-webhook-secret";

interface ProvisionedUser {
  userId: string;
  pseudo: string;
  deviceId: string;
  token: string;
}

describe(
  "tournois réels bout-en-bout (inscriptions Mobile Money, votes anti-triche, finale en direct, régie)",
  { skip: databaseUrl ? false : "DATABASE_URL_TEST absent" },
  () => {
    const schema = `tournoi_e2e_${randomBytes(4).toString("hex")}`;
    const admin = new pg.Pool({ connectionString: databaseUrl });
    const db = createPool({ databaseUrl: databaseUrl ?? "", databaseSchema: schema });
    let clock = Date.parse("2026-11-15T18:00:00Z");
    let app: INestApplication;
    let battlesService: BattlesService;
    let url = "";
    let regieUser: ProvisionedUser;
    const sockets: Socket[] = [];

    before(async () => {
      await admin.query(`create schema ${schema}`);
      await migrate(db);

      const config: AppConfig = {
        port: 0,
        databaseUrl: databaseUrl ?? "",
        databaseSchema: schema,
        regieToken: "regie-e2e-token",
        devIdentity: false,
        tickMs: 0,
        nodeEnv: "test",
        jwtSecret: JWT_SECRET,
        googleClientIds: [],
        facebookAppId: "",
        facebookAppSecret: "",
        paymentMode: "sandbox",
        fedapaySecretKey: "",
        fedapayWebhookSecret: FEDAPAY_WEBHOOK_SECRET,
        kkiapayPrivateKey: "",
        kkiapaySecret: "",
        kkiapayWebhookSecret: KKIAPAY_WEBHOOK_SECRET,
      };

      const moduleRef = await Test.createTestingModule({
        imports: [AppModule.register(config, { now: () => new Date(clock) })],
      }).compile();

      app = moduleRef.createNestApplication({ rawBody: true, logger: false });
      configureApp(app);
      await app.listen(0);

      url = `http://localhost:${(app.getHttpServer().address() as AddressInfo).port}`;
      battlesService = app.get(BattlesService);
      regieUser = await provisionUser("RegieChef", "regie-device-main", ["regie"]);
    });

    after(async () => {
      for (const socket of sockets) socket.disconnect();
      await app?.close();
      await db.end();
      await admin.query(`drop schema ${schema} cascade`);
      await admin.end();
    });

    async function provisionUser(
      pseudo: string,
      deviceId: string,
      roles: ReadonlyArray<"regie" | "admin"> = [],
    ): Promise<ProvisionedUser> {
      const email = `${pseudo.toLowerCase()}_${randomBytes(3).toString("hex")}@arene.bj`;
      const inserted = await db.query<{ id: string }>(
        `insert into users (email, email_verified_at, pseudo, created_at)
         values ($1, now(), $2, now() - interval '10 days')
         returning id`,
        [email, pseudo],
      );
      const userId = inserted.rows[0]!.id;
      for (const role of roles) {
        await db.query("insert into user_roles (user_id, role) values ($1, $2)", [userId, role]);
      }
      await db.query(
        "insert into devices (user_id, device_key, device_version, platform) values ($1, $2, 0, 'android')",
        [userId, deviceId],
      );
      const token = await new SignJWT({
        roles,
        deviceId,
        deviceVersion: 0,
      })
        .setProtectedHeader({ alg: "HS256" })
        .setSubject(userId)
        .setIssuedAt()
        .setExpirationTime("2h")
        .sign(new TextEncoder().encode(JWT_SECRET));

      return { userId, pseudo, deviceId, token };
    }

    async function api<T>(
      method: "GET" | "POST",
      path: string,
      options: { token?: string; body?: unknown; headers?: Record<string, string>; expectedStatus?: number } = {},
    ): Promise<{ status: number; data: T }> {
      const headers: Record<string, string> = { ...(options.headers ?? {}) };
      if (options.token) headers.authorization = `Bearer ${options.token}`;
      if (options.body !== undefined) headers["content-type"] = "application/json";

      const response = await fetch(`${url}${path}`, {
        method,
        headers,
        body: options.body !== undefined ? JSON.stringify(options.body) : undefined,
      });

      const text = await response.text();
      if (options.expectedStatus !== undefined) {
        assert.equal(response.status, options.expectedStatus, `${method} ${path} -> ${response.status}: ${text}`);
      } else {
        assert.ok(response.ok, `${method} ${path} en échec (${response.status}): ${text}`);
      }
      return {
        status: response.status,
        data: (text ? JSON.parse(text) : null) as T,
      };
    }

    function signFedapay(rawBody: string, timestamp = 1_760_000_000): string {
      const hmac = createHmac("sha256", FEDAPAY_WEBHOOK_SECRET)
        .update(`${timestamp}.${rawBody}`)
        .digest("hex");
      return `t=${timestamp},s=${hmac}`;
    }

    function signKkiapay(rawBody: string): string {
      return createHmac("sha256", KKIAPAY_WEBHOOK_SECRET).update(rawBody).digest("hex");
    }

    async function connectSpectatorSocket(user: ProvisionedUser): Promise<{ socket: Socket; received: ArenaEvent[] }> {
      const socket = io(url, {
        auth: { token: user.token },
        transports: ["websocket"],
      });
      sockets.push(socket);
      const received: ArenaEvent[] = [];
      socket.on("event", (event: ArenaEvent) => received.push(event));
      await new Promise<void>((resolve, reject) => {
        socket.once("connect", resolve).once("connect_error", reject);
      });
      return { socket, received };
    }

    async function waitFor(condition: () => boolean): Promise<void> {
      for (let i = 0; i < 100 && !condition(); i++) {
        await new Promise((r) => setTimeout(r, 20));
      }
      assert.ok(condition(), "délai d'attente dépassé sur le flux temps réel");
    }

    it("exécute un tournoi complet à 8 candidats : inscriptions Mobile Money, quarts, demies, finale en direct et clôture", async () => {
      // 1. Vérifier que la création sans autorisation régie est refusée (401)
      await api("POST", "/tournaments", {
        body: {
          title: "Accès interdit",
          category: "Danse",
          slotsCount: 8,
          entryFeeFcfa: 5000,
          guaranteedPrizeFcfa: 100000,
        },
        expectedStatus: 401,
      });

      // 2. La régie crée un tournoi réel B2B + inscriptions payantes (8 candidats)
      const { data: tournament } = await api<{ id: string; status: string }>("POST", "/tournaments", {
        token: regieUser.token,
        expectedStatus: 201,
        body: {
          title: "Cotonou Street Cup — Édition 1",
          category: "Danse & Freestyle",
          organizerName: "Cotonou Live",
          organizerType: "B2B_PARTNER",
          slotsCount: 8,
          entryFeeFcfa: 5000,
          guaranteedPrizeFcfa: 100000,
          areneCommissionBps: 2500, // 25 % Arène, 75 % cashprize
          b2bPackageFcfa: 200000,
        },
      });
      assert.equal(tournament.status, "REGISTRATION");

      // 3. Inscription des 8 créateurs + paiement des frais d'inscription via FedaPay / KkiaPay
      const creatorNames = ["Zenith", "Nova", "Afi", "Kenza", "DakoStyle", "Lina", "Sena", "Koffi"];
      const candidates: Array<{ user: ProvisionedUser; entryId: string }> = [];

      for (let idx = 0; idx < creatorNames.length; idx++) {
        const name = creatorNames[idx]!;
        const candidateUser = await provisionUser(name, `device-cand-${idx + 1}`);
        const { data: entry } = await api<{ id: string; entryStatus: string }>(
          "POST",
          `/tournaments/${tournament.id}/entries`,
          {
            token: candidateUser.token,
            expectedStatus: 201,
            body: {
              displayName: name,
              videoUrl: `https://media.arene.bj/videos/${name.toLowerCase()}.mp4`,
            },
          },
        );
        assert.equal(entry.entryStatus, "PENDING");

        const useFedapay = idx % 2 === 0;
        const { data: payment } = await api<{ id: string; status: string; amountFcfa: number }>(
          "POST",
          "/payments/checkout",
          {
            token: candidateUser.token,
            expectedStatus: 201,
            body: {
              idempotencyKey: `entry-pay-${tournament.id}-${idx}`,
              provider: useFedapay ? "FEDAPAY" : "KKIAPAY",
              purpose: "TOURNAMENT_ENTRY",
              phoneNumber: `01 97 00 00 0${idx}`,
              tournamentId: tournament.id,
            },
          },
        );
        assert.equal(payment.status, "PENDING");
        assert.equal(payment.amountFcfa, 5000);

        const webhookPayload = JSON.stringify({
          status: "approved",
          transactionId: `tx_entry_${idx}`,
          metadata: { paymentId: payment.id },
        });

        // Vérifier qu'une signature webhook falsifiée est rejetée
        if (idx === 0) {
          await api("POST", "/payments/webhooks/fedapay", {
            expectedStatus: 401,
            headers: { "x-fedapay-signature": "t=123,s=deadbeef" },
            body: JSON.parse(webhookPayload),
          });
        }

        const webhookHeaders: Record<string, string> = useFedapay
          ? { "x-fedapay-signature": signFedapay(webhookPayload) }
          : { "x-kkiapay-signature": signKkiapay(webhookPayload) };

        const { data: hookRes } = await api<{ received: boolean; alreadyConfirmed: boolean }>(
          "POST",
          `/payments/webhooks/${useFedapay ? "fedapay" : "kkiapay"}`,
          {
            expectedStatus: 200,
            headers: webhookHeaders,
            body: JSON.parse(webhookPayload),
          },
        );
        assert.equal(hookRes.received, true);
        assert.equal(hookRes.alreadyConfirmed, false);

        // Replay idempotent du même webhook
        const { data: replayRes } = await api<{ alreadyConfirmed: boolean }>(
          "POST",
          `/payments/webhooks/${useFedapay ? "fedapay" : "kkiapay"}`,
          {
            expectedStatus: 200,
            headers: webhookHeaders,
            body: JSON.parse(webhookPayload),
          },
        );
        assert.equal(replayRes.alreadyConfirmed, true);

        // Validation finale par la régie avec tête de série 1..8
        const { data: validated } = await api<{ entryStatus: string; seed: number }>(
          "POST",
          `/tournaments/${tournament.id}/entries/${entry.id}/validate`,
          {
            token: regieUser.token,
            expectedStatus: 201,
            body: { seed: idx + 1 },
          },
        );
        assert.equal(validated.entryStatus, "VALIDATED");
        candidates.push({ user: candidateUser, entryId: entry.id });
      }

      // 4. Lancement du tableau à 8 par la régie
      const { data: launched } = await api<{
        matches: Array<{
          id: string;
          roundNumber: number;
          matchOrder: number;
          stageName: string;
          mode: string;
          creatorA: string | null;
          creatorB: string | null;
          status: string;
        }>;
      }>("POST", `/tournaments/${tournament.id}/start`, {
        token: regieUser.token,
        expectedStatus: 201,
      });

      assert.equal(launched.matches.length, 7);
      const quarterFinals = launched.matches.filter((m) => m.roundNumber === 1);
      assert.equal(quarterFinals.length, 4);
      assert.ok(quarterFinals.every((m) => m.status === "OPEN" && m.mode === "RECORDED"));
      assert.equal(launched.matches.find((m) => m.roundNumber === 3)?.mode, "LIVE");

      // Vérifier le seeding officiel (1 vs 8 dans le premier quart)
      assert.equal(quarterFinals[0]!.creatorA, candidates[0]!.user.userId);
      assert.equal(quarterFinals[0]!.creatorB, candidates[7]!.user.userId);

      // 5. Votes publics gratuits + anti-triche sur les 4 quarts de finale
      const voter1 = await provisionUser("VotantAfi", "phone-voter-1");
      const voter2SamePhone = await provisionUser("VotantClone", "phone-voter-1");
      const voter3 = await provisionUser("VotantKoffi", "phone-voter-3");

      // Un candidat ne peut pas voter dans son propre duel
      const { data: selfVote } = await api<{ accepted: boolean; reason?: string }>(
        "POST",
        `/tournaments/${tournament.id}/matches/${quarterFinals[0]!.id}/vote`,
        {
          token: candidates[0]!.user.token,
          expectedStatus: 201,
          body: { side: "A" },
        },
      );
      assert.deepEqual(selfVote, { accepted: false, reason: "PARTICIPANT" });

      for (let q = 0; q < quarterFinals.length; q++) {
        const match = quarterFinals[q]!;
        const v1 = await api<{ accepted: boolean; votesA: number; votesB: number }>(
          "POST",
          `/tournaments/${tournament.id}/matches/${match.id}/vote`,
          { token: voter1.token, expectedStatus: 201, body: { side: "A" } },
        );
        assert.equal(v1.data.accepted, true);

        if (q === 0) {
          // Double vote même compte refusé
          const dupAccount = await api<{ accepted: boolean; reason?: string }>(
            "POST",
            `/tournaments/${tournament.id}/matches/${match.id}/vote`,
            { token: voter1.token, expectedStatus: 201, body: { side: "B" } },
          );
          assert.deepEqual(dupAccount.data, { accepted: false, reason: "ALREADY_VOTED" });

          // Double vote même téléphone refusé
          const dupDevice = await api<{ accepted: boolean; reason?: string }>(
            "POST",
            `/tournaments/${tournament.id}/matches/${match.id}/vote`,
            { token: voter2SamePhone.token, expectedStatus: 201, body: { side: "B" } },
          );
          assert.deepEqual(dupDevice.data, { accepted: false, reason: "DEVICE_ALREADY_VOTED" });
        }

        const v3 = await api<{ accepted: boolean; votesA: number }>(
          "POST",
          `/tournaments/${tournament.id}/matches/${match.id}/vote`,
          { token: voter3.token, expectedStatus: 201, body: { side: "A" } },
        );
        assert.equal(v3.data.accepted, true);
        assert.equal(v3.data.votesA, 2);

        // Révélation du quart par la régie -> fait avancer automatiquement les 4 vainqueurs en demi-finales
        const { data: qReveal } = await api<{ winnerSide: Side; tournamentEnded: boolean }>(
          "POST",
          `/tournaments/${tournament.id}/matches/${match.id}/reveal`,
          { token: regieUser.token, expectedStatus: 201 },
        );
        assert.equal(qReveal.winnerSide, "A");
        assert.equal(qReveal.tournamentEnded, false);
      }

      // 6. Demi-finales désormais OPEN : votes & révélations
      const { data: afterQuarters } = await api<{
        tournament: { currentRound: number; status: string };
        matches: Array<{ id: string; roundNumber: number; status: string; creatorA: string | null; creatorB: string | null }>;
      }>("GET", `/tournaments/${tournament.id}`);

      const semifinals = afterQuarters.matches.filter((m) => m.roundNumber === 2);
      assert.equal(semifinals.length, 2);
      assert.ok(semifinals.every((s) => s.status === "OPEN" && s.creatorA && s.creatorB));

      for (const semi of semifinals) {
        await api("POST", `/tournaments/${tournament.id}/matches/${semi.id}/vote`, {
          token: voter1.token,
          expectedStatus: 201,
          body: { side: "A" },
        });
        const { data: semiReveal } = await api<{ winnerSide: Side; tournamentEnded: boolean }>(
          "POST",
          `/tournaments/${tournament.id}/matches/${semi.id}/reveal`,
          { token: regieUser.token, expectedStatus: 201 },
        );
        assert.equal(semiReveal.winnerSide, "A");
        assert.equal(semiReveal.tournamentEnded, false);
      }

      // 7. Grande Finale en direct : bataille live + Socket.IO + recharge & cadeau Mobile Money
      const { data: beforeFinal } = await api<{
        matches: Array<{ id: string; roundNumber: number; status: string; creatorA: string; creatorB: string }>;
      }>("GET", `/tournaments/${tournament.id}`);
      const finalMatch = beforeFinal.matches.find((m) => m.roundNumber === 3)!;
      assert.equal(finalMatch.status, "OPEN");

      const { data: liveBattle } = await api<{ id: string }>("POST", "/battles", {
        token: regieUser.token,
        expectedStatus: 201,
        body: {
          creatorA: finalMatch.creatorA,
          creatorB: finalMatch.creatorB,
          jurors: [],
          finalTierMinSupporters: 2,
        },
      });

      await api("POST", `/tournaments/${tournament.id}/matches/${finalMatch.id}/live-battle`, {
        token: regieUser.token,
        expectedStatus: 201,
        body: { battleId: liveBattle.id },
      });

      for (const step of ["preparation", "start", "rounds"]) {
        await api("POST", `/battles/${liveBattle.id}/${step}`, {
          token: regieUser.token,
          expectedStatus: 201,
        });
      }

      const spectator = await provisionUser("SupporterLive", "phone-supporter-live");
      const { socket, received } = await connectSpectatorSocket(spectator);
      const joinAck = (await socket.timeout(2000).emitWithAck("battle:join", {
        battleId: liveBattle.id,
        lastSeq: 0,
      })) as { ok: boolean };
      assert.equal(joinAck.ok, true);

      // Recharge Mobile Money 1 000 FCFA puis envoi cadeau Tambour de Nuit (500 FCFA) pendant le direct
      const { data: topupCheckout } = await api<{ id: string }>("POST", "/payments/checkout", {
        token: spectator.token,
        expectedStatus: 201,
        body: {
          idempotencyKey: `topup-final-${tournament.id}`,
          provider: "FEDAPAY",
          purpose: "WALLET_TOPUP",
          phoneNumber: "01 97 11 22 33",
          packCode: "pack_1000",
        },
      });
      await api("POST", `/payments/sandbox/${topupCheckout.id}/confirm`, {
        token: regieUser.token,
        expectedStatus: 201,
      });

      const { data: giftRes } = await api<{ giftId: string; newBalance: number; itemCode: string }>(
        "POST",
        "/payments/gifts",
        {
          token: spectator.token,
          expectedStatus: 201,
          body: {
            idempotencyKey: `gift-final-${tournament.id}`,
            battleId: liveBattle.id,
            side: "A",
            recipientUserId: finalMatch.creatorA,
            donorName: spectator.pseudo,
            itemCode: "tambour_nuit",
          },
        },
      );
      assert.equal(giftRes.newBalance, 500);
      assert.equal(giftRes.itemCode, "tambour_nuit");

      await waitFor(() => received.some((e) => e.type === "GIFT_CONFIRMED" && e.itemCode === "tambour_nuit"));

      // Passages, vote secret Socket.IO et révélation officielle du direct
      for (const side of ["A", "B"] as const) {
        await api("POST", `/battles/${liveBattle.id}/performances`, {
          token: regieUser.token,
          expectedStatus: 201,
          body: { side },
        });
        assert.deepEqual(
          await socket.timeout(2000).emitWithAck("battle:watching", { battleId: liveBattle.id, side }),
          { ok: true },
        );
      }
      await api("POST", `/battles/${liveBattle.id}/vote/open`, { token: regieUser.token, expectedStatus: 201 });
      assert.deepEqual(
        await socket.timeout(2000).emitWithAck("battle:vote", { battleId: liveBattle.id, side: "A" }),
        { accepted: true },
      );

      clock += rules.VOTE_WINDOW_MS;
      await battlesService.tick();
      const { data: battleReveal } = await api<{ winner: Side }>("POST", `/battles/${liveBattle.id}/reveal`, {
        token: regieUser.token,
        expectedStatus: 201,
      });
      assert.equal(battleReveal.winner, "A");

      // Clôture officielle de la finale dans le tournoi -> Champion désigné !
      const { data: finalOutcome } = await api<{
        winnerSide: Side;
        winnerUserId: string;
        tournamentEnded: boolean;
      }>("POST", `/tournaments/${tournament.id}/matches/${finalMatch.id}/reveal`, {
        token: regieUser.token,
        expectedStatus: 201,
        body: { tiebreakWinnerSide: battleReveal.winner },
      });
      assert.equal(finalOutcome.tournamentEnded, true);
      assert.equal(finalOutcome.winnerUserId, finalMatch.creatorA);

      // 8. Vérification finale du tournoi terminé, du portefeuille et du bilan financier régie en FCFA entiers
      const { data: finalRegie } = await api<{
        tournament: { status: string; winnerUserId: string };
        finances: {
          validatedCount: number;
          totalEntryCollectedFcfa: number;
          entryCommissionFcfa: number;
          entryPrizeContributionFcfa: number;
          totalPrizePoolFcfa: number;
          b2bPackageFcfa: number;
          totalAreneRevenueFcfa: number;
        };
        entries: Array<{ userId: string; entryStatus: string }>;
      }>("GET", `/tournaments/${tournament.id}/regie`, { token: regieUser.token });

      assert.equal(finalRegie.tournament.status, "ENDED");
      assert.equal(finalRegie.tournament.winnerUserId, finalMatch.creatorA);
      assert.equal(finalRegie.finances.validatedCount, 8);
      assert.equal(finalRegie.finances.totalEntryCollectedFcfa, 40_000);
      assert.equal(finalRegie.finances.entryCommissionFcfa, 10_000);
      assert.equal(finalRegie.finances.entryPrizeContributionFcfa, 30_000);
      assert.equal(finalRegie.finances.totalPrizePoolFcfa, 130_000);
      assert.equal(finalRegie.finances.b2bPackageFcfa, 200_000);
      assert.equal(finalRegie.finances.totalAreneRevenueFcfa, 210_000);

      const championEntry = finalRegie.entries.find((e) => e.userId === finalMatch.creatorA);
      assert.equal(championEntry?.entryStatus, "CHAMPION");

      const { data: wallet } = await api<{ balanceCredits: number; spentTodayFcfa: number }>("GET", "/payments/wallet", {
        token: spectator.token,
      });
      assert.equal(wallet.balanceCredits, 500);
      assert.equal(wallet.spentTodayFcfa, 500);

      const { data: revenue } = await api<{
        totalConfirmedFcfa: number;
        topupsFcfa: number;
        tournamentEntriesFcfa: number;
        areneRevenueFcfa: number;
        confirmedPaymentsCount: number;
      }>("GET", "/payments/regie/summary", { token: regieUser.token });

      assert.equal(revenue.tournamentEntriesFcfa, 40_000);
      assert.equal(revenue.topupsFcfa, 1_000);
      assert.equal(revenue.totalConfirmedFcfa, 41_000);
      assert.equal(revenue.areneRevenueFcfa, 10_000);
      assert.equal(revenue.confirmedPaymentsCount, 9);
    });

    it("génère et lance un tournoi réel à 16 candidats (Huitièmes -> Quarts -> Demies -> Finale)", async () => {
      const { data: tournament16 } = await api<{ id: string }>("POST", "/tournaments", {
        token: regieUser.token,
        expectedStatus: 201,
        body: {
          title: "Grand Tournoi National Bénin 16",
          category: "Afrobeat",
          organizerName: "Arène Officielle",
          organizerType: "ARENE",
          slotsCount: 16,
          entryFeeFcfa: 0,
          guaranteedPrizeFcfa: 250000,
        },
      });

      for (let i = 1; i <= 16; i++) {
        const user = await provisionUser(`Artiste${i}`, `device-16-${i}`);
        const { data: entry } = await api<{ id: string; entryStatus: string }>(
          "POST",
          `/tournaments/${tournament16.id}/entries`,
          {
            token: user.token,
            expectedStatus: 201,
            body: { displayName: `Artiste ${i}` },
          },
        );
        assert.equal(entry.entryStatus, "PAID");
        await api("POST", `/tournaments/${tournament16.id}/entries/${entry.id}/validate`, {
          token: regieUser.token,
          expectedStatus: 201,
          body: { seed: i },
        });
      }

      const { data: launched } = await api<{
        matches: Array<{ roundNumber: number; stageName: string; status: string; mode: string }>;
      }>("POST", `/tournaments/${tournament16.id}/start`, {
        token: regieUser.token,
        expectedStatus: 201,
      });

      assert.equal(launched.matches.length, 15);
      const roundOf16 = launched.matches.filter((m) => m.roundNumber === 1);
      assert.equal(roundOf16.length, 8);
      assert.ok(roundOf16.every((m) => m.stageName === "ROUND_OF_16" && m.status === "OPEN"));
      assert.equal(launched.matches.filter((m) => m.roundNumber === 4)[0]?.mode, "LIVE");
    });
  },
);
