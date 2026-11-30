import type { OfficialEvent, Side } from "@arene/contracts";
import { HttpException, Inject, UnauthorizedException } from "@nestjs/common";
import {
  ConnectedSocket,
  MessageBody,
  SubscribeMessage,
  WebSocketGateway,
  WebSocketServer,
  type OnGatewayConnection,
  type OnGatewayInit,
} from "@nestjs/websockets";
import type { Server, Socket } from "socket.io";
import { CONFIG, type AppConfig } from "../config.ts";
import { AuthService } from "../auth/auth.service.ts";
import type { Voter } from "./battle.ts";
import { RuleViolation } from "./errors.ts";
import { BattlesService, type VoteAck } from "./battles.service.ts";

/** Coups de tambour acceptés par connexion et par seconde (anti-robots). */
const DRUMS_PER_SECOND = 10;

type JoinAck = { ok: true; events: OfficialEvent[] } | { ok: false; reason: "BAD_REQUEST" | "UNKNOWN_BATTLE" };
type ActionAck = { ok: true } | { ok: false; reason: string };
/** Réponse au vote : celle du service, ou un refus avant même le moteur (connexion, requête). */
type VoteReply = VoteAck | { accepted: false; reason: string };

interface SocketState {
  voter: Voter | null;
  battles: Set<string>;
  drumWindow: { startedAt: number; count: number };
}

const room = (battleId: string) => `battle:${battleId}`;
const isSide = (value: unknown): value is Side => value === "A" || value === "B";
const isId = (value: unknown): value is string => typeof value === "string" && value.length > 0 && value.length <= 64;

/**
 * Temps réel des spectateurs (application et arène Unity), sur Socket.IO.
 *
 * Le client rejoint une bataille avec son dernier numéro vu (`battle:join`) et reçoit en réponse les
 * événements manqués, puis le flux `event` : officiels (avec seq) et éphémères (énergie). Il ignore
 * un seq déjà vu ; s'il voit un trou, il rejoint de nouveau avec son dernier seq.
 */
@WebSocketGateway()
export class BattlesGateway implements OnGatewayInit, OnGatewayConnection {
  @WebSocketServer() server!: Server;

  private readonly battles: BattlesService;
  private readonly config: AppConfig;
  private readonly auth: AuthService;

  constructor(battles: BattlesService, @Inject(CONFIG) config: AppConfig, auth: AuthService) {
    this.battles = battles;
    this.config = config;
    this.auth = auth;
  }

  afterInit(): void {
    this.battles.broadcasts.subscribe(({ battleId, event }) => this.server.to(room(battleId)).emit("event", event));
  }

  async handleConnection(socket: Socket): Promise<void> {
    const state: SocketState = { voter: null, battles: new Set(), drumWindow: { startedAt: 0, count: 0 } };
    socket.data = state;
    const auth = socket.handshake.auth as Record<string, unknown>;
    if (typeof auth.token === "string") {
      try {
        const identity = await this.auth.verifyAccessToken(auth.token);
        state.voter = {
          userId: identity.userId,
          deviceId: identity.deviceId,
          accountVerified: identity.accountVerified,
          accountCreatedAt: identity.accountCreatedAt,
        };
        return;
      } catch (error) {
        if (!(error instanceof UnauthorizedException)) throw error;
      }
    }
    state.voter = this.identifyForTests(socket);
  }

  @SubscribeMessage("battle:join")
  async join(@ConnectedSocket() socket: Socket, @MessageBody() body: { battleId?: unknown; lastSeq?: unknown }): Promise<JoinAck> {
    const lastSeq = body?.lastSeq ?? 0;
    if (!isId(body?.battleId) || typeof lastSeq !== "number" || !Number.isInteger(lastSeq) || lastSeq < 0) {
      return { ok: false, reason: "BAD_REQUEST" };
    }
    // La salle d'abord, le journal ensuite : rien ne passe entre les deux (au pire un doublon, ignoré par seq).
    await socket.join(room(body.battleId));
    const events = await this.battles.eventsAfter(body.battleId, lastSeq);
    if (!events) {
      await socket.leave(room(body.battleId));
      return { ok: false, reason: "UNKNOWN_BATTLE" };
    }
    this.state(socket).battles.add(body.battleId);
    return { ok: true, events };
  }

  /** Le spectateur regarde le passage en cours : condition pour que son vote compte (D-011). */
  @SubscribeMessage("battle:watching")
  watching(@ConnectedSocket() socket: Socket, @MessageBody() body: { battleId?: unknown; side?: unknown }): ActionAck {
    return this.act(socket, body, (battleId, voter, side) =>
      this.battles.markWatching(battleId, voter.userId, side) ? { ok: true } : { ok: false, reason: "NOT_PERFORMING" },
    );
  }

  @SubscribeMessage("battle:vote")
  async vote(@ConnectedSocket() socket: Socket, @MessageBody() body: { battleId?: unknown; side?: unknown }): Promise<VoteReply> {
    const checked = this.check(socket, body);
    if ("reason" in checked) return { accepted: false, reason: checked.reason };
    try {
      return await this.battles.submitVote(checked.battleId, checked.voter, checked.side);
    } catch (error) {
      return { accepted: false, reason: reasonOf(error) };
    }
  }

  /** Tambour : sans réponse, pour rester léger. Au-delà de la limite, les coups sont ignorés. */
  @SubscribeMessage("battle:drum")
  drum(@ConnectedSocket() socket: Socket, @MessageBody() body: { battleId?: unknown; side?: unknown }): void {
    const window = this.state(socket).drumWindow;
    const now = Date.now();
    if (now - window.startedAt >= 1000) Object.assign(window, { startedAt: now, count: 0 });
    if (++window.count > DRUMS_PER_SECOND) return;
    this.act(socket, body, (battleId, voter, side) => {
      this.battles.drum(battleId, voter.userId, side);
      return { ok: true };
    });
  }

  private act(
    socket: Socket,
    body: { battleId?: unknown; side?: unknown },
    run: (battleId: string, voter: Voter, side: Side) => ActionAck,
  ): ActionAck {
    const checked = this.check(socket, body);
    if ("reason" in checked) return { ok: false, reason: checked.reason };
    try {
      return run(checked.battleId, checked.voter, checked.side);
    } catch (error) {
      return { ok: false, reason: reasonOf(error) };
    }
  }

  private check(
    socket: Socket,
    body: { battleId?: unknown; side?: unknown },
  ): { battleId: string; voter: Voter; side: Side } | { reason: string } {
    const { voter, battles } = this.state(socket);
    if (!voter) return { reason: "NOT_AUTHENTICATED" };
    if (!isId(body?.battleId) || !isSide(body?.side)) return { reason: "BAD_REQUEST" };
    if (!battles.has(body.battleId)) return { reason: "NOT_JOINED" };
    return { battleId: body.battleId, voter, side: body.side };
  }

  /**
   * Compatibilité des seuls tests de bataille historiques : l'application en production doit fournir un JWT.
   */
  private identifyForTests(socket: Socket): Voter | null {
    if (!this.config.devIdentity || this.config.nodeEnv !== "test") return null;
    const auth = socket.handshake.auth as Record<string, unknown>;
    if (!isId(auth.userId) || !isId(auth.deviceId)) return null;
    const createdAt = typeof auth.accountCreatedAt === "string" ? new Date(auth.accountCreatedAt) : new Date(0);
    return {
      userId: auth.userId,
      deviceId: auth.deviceId,
      accountVerified: auth.accountVerified !== false,
      accountCreatedAt: Number.isNaN(createdAt.getTime()) ? new Date(0) : createdAt,
    };
  }

  private state(socket: Socket): SocketState {
    return socket.data as SocketState;
  }
}

function reasonOf(error: unknown): string {
  if (error instanceof RuleViolation) return error.code;
  if (error instanceof HttpException) return error.getStatus() === 404 ? "UNKNOWN_BATTLE" : "RETRY";
  console.error("Action spectateur en échec", error);
  return "RETRY";
}
