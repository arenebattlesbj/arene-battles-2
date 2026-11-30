import "reflect-metadata";
import type { ArenaEvent, OfficialEvent } from "@arene/contracts";
import type { INestApplication } from "@nestjs/common";
import { Test } from "@nestjs/testing";
import assert from "node:assert/strict";
import { randomBytes } from "node:crypto";
import { SignJWT } from "jose";
import type { AddressInfo } from "node:net";
import { after, before, describe, it } from "node:test";
import pg from "pg";
import { io, type Socket } from "socket.io-client";
import { AppModule, configureApp } from "../app.module.ts";
import type { AppConfig } from "../config.ts";
import { createPool, migrate } from "../db/database.ts";
import { BattlesService } from "./battles.service.ts";
import * as rules from "./rules.ts";

// Bout en bout contre un vrai PostgreSQL, dans un schéma jetable. Exemple :
// DATABASE_URL_TEST=postgres://arene:arene@localhost:5435/arene pnpm --filter @arene/api test
const databaseUrl = process.env.DATABASE_URL_TEST;
let TOKEN = "";
const DAY = 24 * 3600 * 1000;
const JWT_SECRET_FOR_TESTS = "arene-test-secret-0123456789abcdef";

describe("serveur temps réel et PostgreSQL", { skip: databaseUrl ? false : "DATABASE_URL_TEST absent" }, () => {
  const schema = `test_${randomBytes(4).toString("hex")}`;
  const admin = new pg.Pool({ connectionString: databaseUrl });
  const db = createPool({ databaseUrl: databaseUrl ?? "", databaseSchema: schema });
  let clock = Date.parse("2026-11-01T18:00:00Z");
  let app: INestApplication;
  let service: BattlesService;
  let url = "";
  const sockets: Socket[] = [];

  before(async () => {
    await admin.query(`create schema ${schema}`);
    await migrate(db);
    const regieUser = await db.query<{ id: string }>(
      "insert into users (email, email_verified_at, pseudo) values ('regie@example.test', now(), 'RegieE2e') returning id",
    );
    const regieUserId = regieUser.rows[0]!.id;
    await db.query("insert into user_roles (user_id, role) values ($1, 'regie')", [regieUserId]);
    await db.query("insert into devices (user_id, device_key, platform) values ($1, 'regie-device', 'web')", [regieUserId]);
    TOKEN = await new SignJWT({
      roles: ["regie"],
      accountVerified: true,
      accountCreatedAt: new Date(clock - 10 * DAY).toISOString(),
      deviceId: "regie-device",
      deviceVersion: 0,
    })
      .setProtectedHeader({ alg: "HS256" })
      .setSubject(regieUserId)
      .setIssuedAt()
      .setExpirationTime("1h")
      .sign(new TextEncoder().encode(JWT_SECRET_FOR_TESTS));
    const config: AppConfig = {
      port: 0,
      databaseUrl: databaseUrl ?? "",
      databaseSchema: schema,
      regieToken: "regie-test",
      devIdentity: true,
      tickMs: 0,
      nodeEnv: "test",
      jwtSecret: JWT_SECRET_FOR_TESTS,
      googleClientIds: [],
      facebookAppId: "",
      facebookAppSecret: "",
      paymentMode: "sandbox",
      fedapaySecretKey: "",
      fedapayWebhookSecret: "",
      kkiapayPrivateKey: "",
      kkiapaySecret: "",
      kkiapayWebhookSecret: "",
    };
    const moduleRef = await Test.createTestingModule({ imports: [AppModule.register(config, { now: () => new Date(clock) })] }).compile();
    app = moduleRef.createNestApplication({ logger: false });
    configureApp(app);
    await app.listen(0);
    url = `http://localhost:${(app.getHttpServer().address() as AddressInfo).port}`;
    service = app.get(BattlesService);
  });

  after(async () => {
    for (const socket of sockets) socket.disconnect();
    await app?.close();
    await db.end();
    await admin.query(`drop schema ${schema} cascade`);
    await admin.end();
  });

  function regie(path: string, body?: unknown, token: string | null = TOKEN): Promise<Response> {
    const headers: Record<string, string> = { "content-type": "application/json" };
    if (token) headers.authorization = `Bearer ${token}`;
    return fetch(url + path, { method: "POST", headers, body: JSON.stringify(body ?? {}) });
  }

  async function ok(response: Promise<Response>): Promise<Response> {
    const res = await response;
    assert.ok(res.ok, `${res.status} ${await res.clone().text()}`);
    return res;
  }

  /** Un spectateur, avec un compte créé il y a 10 jours. */
  async function phone(userId: string, deviceId: string): Promise<{ socket: Socket; received: ArenaEvent[] }> {
    const socket = io(url, { auth: { userId, deviceId, accountCreatedAt: new Date(clock - 10 * DAY).toISOString() }, transports: ["websocket"] });
    sockets.push(socket);
    const received: ArenaEvent[] = [];
    socket.on("event", (event: ArenaEvent) => received.push(event));
    await new Promise<void>((resolve, reject) => socket.once("connect", resolve).once("connect_error", reject));
    return { socket, received };
  }

  const send = (socket: Socket, name: string, payload: unknown) => socket.timeout(2000).emitWithAck(name, payload);

  async function waitFor(condition: () => boolean): Promise<void> {
    for (let i = 0; i < 100 && !condition(); i++) await new Promise((r) => setTimeout(r, 20));
    assert.ok(condition(), "délai dépassé");
  }

  async function newBattle(): Promise<string> {
    const res = await ok(regie("/battles", { creatorA: "crea-a", creatorB: "crea-b", jurors: ["j1", "j2"], finalTierMinSupporters: 3 }));
    return ((await res.json()) as { id: string }).id;
  }

  /** Manche jusqu'à l'ouverture du vote ; les téléphones donnés regardent les deux passages. */
  async function toVote(id: string, watchers: Socket[]): Promise<void> {
    for (const side of ["A", "B"]) {
      await ok(regie(`/battles/${id}/performances`, { side }));
      for (const socket of watchers) assert.deepEqual(await send(socket, "battle:watching", { battleId: id, side }), { ok: true });
    }
    await ok(regie(`/battles/${id}/vote/open`));
  }

  it("une manche complète : votes uniques en base, événements enregistrés puis diffusés dans l'ordre", async () => {
    const id = await newBattle();
    const p1 = await phone("u1", "d1");
    const p2 = await phone("u2", "d2");
    const p3 = await phone("u3", "d1"); // même appareil que u1
    for (const { socket } of [p1, p2, p3]) {
      assert.deepEqual(await send(socket, "battle:join", { battleId: id, lastSeq: 0 }), { ok: true, events: [] });
    }

    for (const step of ["preparation", "start", "rounds"]) await ok(regie(`/battles/${id}/${step}`));
    await toVote(id, [p1.socket, p2.socket, p3.socket]);

    assert.deepEqual(await send(p1.socket, "battle:vote", { battleId: id, side: "A" }), { accepted: true });
    assert.deepEqual(await send(p1.socket, "battle:vote", { battleId: id, side: "B" }), { accepted: false, reason: "ALREADY_VOTED" });
    assert.deepEqual(await send(p2.socket, "battle:vote", { battleId: id, side: "B" }), { accepted: true });
    assert.deepEqual(await send(p3.socket, "battle:vote", { battleId: id, side: "A" }), { accepted: false, reason: "DEVICE_ALREADY_VOTED" });

    const votes = await db.query("select user_id, side from votes where battle_id = $1 order by user_id", [id]);
    assert.deepEqual(votes.rows, [{ user_id: "u1", side: "A" }, { user_id: "u2", side: "B" }]);

    // La base refuse d'elle-même un deuxième vote du même compte dans la manche.
    await assert.rejects(
      db.query("insert into votes (battle_id, round, user_id, device_id, side, cast_at) values ($1, 1, 'u1', 'd9', 'B', now())", [id]),
      { code: "23505", constraint: "votes_one_per_account" },
    );

    await ok(regie(`/battles/${id}/jury`, { jurorId: "j1", scoreA: 7, scoreB: 5 }));
    await ok(regie(`/battles/${id}/jury`, { jurorId: "j2", scoreA: 6, scoreB: 6 }));

    const early = await regie(`/battles/${id}/reveal`);
    assert.equal(early.status, 409);
    assert.equal(((await early.json()) as { code: string }).code, "VOTE_NOT_CLOSED");

    clock += rules.VOTE_WINDOW_MS;
    await service.tick();
    const reveal = await ok(regie(`/battles/${id}/reveal`));
    assert.equal(((await reveal.json()) as { winner: string }).winner, "A");

    const stored = (await db.query<{ event: OfficialEvent }>("select event from battle_events where battle_id = $1 order by seq", [id])).rows.map(
      (r) => r.event,
    );
    assert.deepEqual(
      stored.map((e) => e.seq),
      stored.map((_, i) => i + 1),
    );
    assert.deepEqual(stored.slice(-2).map((e) => e.type), ["VOTE_CLOSED", "ROUND_REVEALED"]);

    const lastSeq = stored.length;
    await waitFor(() => p1.received.some((e) => "seq" in e && e.seq === lastSeq));
    const official = p1.received.filter((e): e is OfficialEvent => "seq" in e);
    assert.deepEqual(official, stored);
    assert.ok(p1.received.some((e) => e.type === "ENERGY_TICK"));

    // Resynchronisation : un écran qui a vu jusqu'au n° 3 reçoit le reste, par Socket.IO ou par HTTP.
    const rejoin = (await send(p2.socket, "battle:join", { battleId: id, lastSeq: 3 })) as { events: OfficialEvent[] };
    assert.deepEqual(rejoin.events, stored.slice(3));
    const viaHttp = (await (await fetch(`${url}/battles/${id}/events?after=5`)).json()) as OfficialEvent[];
    assert.deepEqual(viaHttp, stored.slice(5));

    // Le journal officiel est en ajout seul.
    await assert.rejects(db.query("update battle_events set type = 'X' where battle_id = $1", [id]), /ajout seul/);
    await assert.rejects(db.query("delete from battle_events where battle_id = $1", [id]), /ajout seul/);
  });

  it("une manche rejouée efface ses votes en base, et chacun peut revoter", async () => {
    const id = await newBattle();
    const p1 = await phone("u10", "d10");
    await send(p1.socket, "battle:join", { battleId: id, lastSeq: 0 });
    for (const step of ["preparation", "start", "rounds"]) await ok(regie(`/battles/${id}/${step}`));
    await toVote(id, [p1.socket]);
    assert.deepEqual(await send(p1.socket, "battle:vote", { battleId: id, side: "B" }), { accepted: true });

    await ok(regie(`/battles/${id}/replay`));
    const count = async () => (await db.query("select count(*)::int as n from votes where battle_id = $1", [id])).rows[0]?.n;
    assert.equal(await count(), 0);

    await toVote(id, [p1.socket]);
    assert.deepEqual(await send(p1.socket, "battle:vote", { battleId: id, side: "A" }), { accepted: true });
    assert.equal(await count(), 1);
  });

  it("la base a le dernier mot : un doublon qu'elle refuse est retiré du moteur", async () => {
    const id = await newBattle();
    const p1 = await phone("u30", "d30");
    await send(p1.socket, "battle:join", { battleId: id, lastSeq: 0 });
    for (const step of ["preparation", "start", "rounds"]) await ok(regie(`/battles/${id}/${step}`));
    await toVote(id, [p1.socket]);
    // Vote déjà en base mais inconnu du moteur (ex. un deuxième serveur) : la contrainte tranche.
    await db.query("insert into votes (battle_id, round, user_id, device_id, side, cast_at) values ($1, 1, 'u30', 'autre', 'A', now())", [id]);
    assert.deepEqual(await send(p1.socket, "battle:vote", { battleId: id, side: "B" }), { accepted: false, reason: "ALREADY_VOTED" });

    await ok(regie(`/battles/${id}/jury`, { jurorId: "j1", scoreA: 5, scoreB: 5 }));
    await ok(regie(`/battles/${id}/jury`, { jurorId: "j2", scoreA: 5, scoreB: 5 }));
    clock += rules.VOTE_WINDOW_MS;
    await service.tick();
    const result = (await (await ok(regie(`/battles/${id}/reveal`))).json()) as { winner: string | null };
    assert.equal(result.winner, null, "le vote refusé par la base ne compte pas : manche nulle");
  });

  it("une bataille sans jury se joue au vote public seul de bout en bout", async () => {
    const created = await ok(regie("/battles", { creatorA: "crea-a", creatorB: "crea-b", finalTierMinSupporters: 3 }));
    const id = ((await created.json()) as { id: string }).id;
    const storedBattle = await db.query<{ jurors: string[] }>("select jurors from battles where id = $1", [id]);
    assert.deepEqual(storedBattle.rows[0]?.jurors, []);

    const spectator = await phone("public-only-user", "public-only-device");
    assert.deepEqual(await send(spectator.socket, "battle:join", { battleId: id, lastSeq: 0 }), { ok: true, events: [] });
    for (const step of ["preparation", "start", "rounds"]) await ok(regie(`/battles/${id}/${step}`));
    await toVote(id, [spectator.socket]);
    assert.deepEqual(await send(spectator.socket, "battle:vote", { battleId: id, side: "A" }), { accepted: true });

    const juryResponse = await regie(`/battles/${id}/jury`, { jurorId: "j1", scoreA: 0, scoreB: 10 });
    assert.equal(juryResponse.status, 409);
    assert.match(await juryResponse.text(), /Cette bataille se joue au vote du public seul/u);

    clock += rules.VOTE_WINDOW_MS;
    await service.tick();
    const reveal = await ok(regie(`/battles/${id}/reveal`));
    assert.equal(((await reveal.json()) as { winner: string }).winner, "A");
    const events = await db.query<{ event: OfficialEvent }>(
      "select event from battle_events where battle_id = $1 and type = 'ROUND_REVEALED'",
      [id],
    );
    const revealed = events.rows[0]?.event;
    assert.ok(revealed?.type === "ROUND_REVEALED");
    assert.equal(revealed.juryCounted, false);
  });

  it("refuse la création avec un seul juré", async () => {
    const response = await regie("/battles", {
      creatorA: "crea-a",
      creatorB: "crea-b",
      jurors: ["j1"],
      finalTierMinSupporters: 3,
    });
    assert.equal(response.status, 400);
  });

  it("la régie est fermée sans jeton, les requêtes invalides sont refusées", async () => {
    const id = await newBattle();
    assert.equal((await regie(`/battles/${id}/preparation`, {}, null)).status, 401);
    assert.equal((await regie(`/battles/${id}/preparation`, {}, "mauvais-jeton")).status, 401);
    assert.equal((await regie(`/battles/${id}/preparation`, {}, "regie-test")).status, 401);
    assert.equal((await regie("/battles/inconnue/preparation")).status, 404);
    assert.equal((await regie(`/battles/${id}/performances`, { side: "C" })).status, 400);
    assert.equal((await regie("/battles", { creatorA: "a", creatorB: "b", jurors: ["j1"], finalTierMinSupporters: 3 })).status, 400);

    const stranger = await phone("u20", "d20");
    assert.deepEqual(await send(stranger.socket, "battle:vote", { battleId: id, side: "A" }), { accepted: false, reason: "NOT_JOINED" });
    assert.deepEqual(await send(stranger.socket, "battle:join", { battleId: "inconnue", lastSeq: 0 }), { ok: false, reason: "UNKNOWN_BATTLE" });
  });
});
