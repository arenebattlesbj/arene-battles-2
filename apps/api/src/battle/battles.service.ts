import type { ArenaEvent, Moment, OfficialEvent, Side } from "@arene/contracts";
import { Inject, Injectable, NotFoundException, ServiceUnavailableException, type OnModuleDestroy, type OnModuleInit } from "@nestjs/common";
import { randomUUID } from "node:crypto";
import { Subject } from "rxjs";
import { CLOCK, type Clock } from "../clock.ts";
import { CONFIG, type AppConfig } from "../config.ts";
import { isUniqueViolation } from "../db/database.ts";
import { Battle, type ConfirmedGift, type VoteRefusal, type Voter } from "./battle.ts";
import { BattleRepository } from "./battle.repository.ts";
import type { RoundResult } from "./scoring.ts";

export interface CreateBattle {
  creators: Record<Side, string>;
  jurors: string[];
  finalTierMinSupporters: number;
}

/** Réponse à un vote. RETRY : la base n'a pas pu l'enregistrer, le vote n'existe pas. */
export type VoteAck = { accepted: true } | { accepted: false; reason: VoteRefusal | "RETRY" };

export interface BattleBroadcast {
  battleId: string;
  event: ArenaEvent;
}

interface LiveBattle {
  battle: Battle;
  /** Dernier numéro enregistré en base, donc diffusé. */
  persistedSeq: number;
  /** Écritures en chaîne : les événements partent en base dans l'ordre, une fois chacun. */
  flushing: Promise<void>;
  /** Votes acceptés par le moteur, en cours d'écriture en base. */
  pendingVotes: Set<Promise<unknown>>;
}

/**
 * Relie le moteur de bataille (en mémoire) à PostgreSQL et au temps réel.
 *
 * Règle d'or : un événement officiel n'est diffusé qu'après avoir été enregistré, et un vote n'est
 * confirmé au spectateur qu'une fois écrit (contraintes d'unicité en base). Si la base est
 * indisponible, les événements restent en attente et le minuteur réessaie, dans l'ordre.
 *
 * Limite connue : une bataille en direct vit en mémoire ; un redémarrage du serveur la perd (la reprise
 * à partir du journal en base est une tâche à venir).
 */
@Injectable()
export class BattlesService implements OnModuleInit, OnModuleDestroy {
  /** Événements prêts à diffuser : officiels (enregistrés) et éphémères (ticks d'énergie). */
  readonly broadcasts = new Subject<BattleBroadcast>();

  private readonly live = new Map<string, LiveBattle>();
  private readonly repository: BattleRepository;
  private readonly clock: Clock;
  private readonly config: AppConfig;
  private timer: NodeJS.Timeout | undefined;
  private ticking = false;

  constructor(repository: BattleRepository, @Inject(CLOCK) clock: Clock, @Inject(CONFIG) config: AppConfig) {
    this.repository = repository;
    this.clock = clock;
    this.config = config;
  }

  onModuleInit(): void {
    if (this.config.tickMs > 0) this.timer = setInterval(() => void this.tick(), this.config.tickMs);
  }

  onModuleDestroy(): void {
    clearInterval(this.timer);
  }

  async create(input: CreateBattle): Promise<string> {
    const id = randomUUID();
    const battle = new Battle({ battleId: id, ...input, now: () => this.clock.now() });
    await this.repository.createBattle({ id, ...input, status: battle.currentStatus });
    this.live.set(id, { battle, persistedSeq: 0, flushing: Promise.resolve(), pendingVotes: new Set() });
    return id;
  }

  // ---------------------------------------------------------------- commandes de la régie

  openPreparation(id: string) {
    return this.command(id, (b) => b.openPreparation());
  }
  start(id: string) {
    return this.command(id, (b) => b.start());
  }
  startRound(id: string) {
    return this.command(id, (b) => b.startRound());
  }
  startPerformance(id: string, side: Side) {
    return this.command(id, (b) => b.startPerformance(side));
  }
  openVote(id: string) {
    return this.command(id, (b) => b.openVote());
  }
  reveal(id: string): Promise<RoundResult> {
    return this.command(id, (b) => b.reveal());
  }
  pause(id: string, reason: string) {
    return this.command(id, (b) => b.pause(reason));
  }
  resume(id: string) {
    return this.command(id, (b) => b.resume());
  }
  replay(id: string) {
    return this.command(id, (b) => b.replay());
  }
  triggerMoment(id: string, moment: Moment) {
    return this.command(id, (b) => b.triggerMoment(moment));
  }
  /** Fin de la bataille : elle quitte la mémoire, son journal reste lisible en base. */
  async end(id: string): Promise<void> {
    await this.command(id, (b) => b.end());
    this.live.delete(id);
  }
  /** Cadeau dont le paiement est déjà vérifié (en attendant la boutique : outil de développement). */
  confirmGift(id: string, gift: ConfirmedGift) {
    return this.command(id, (b) => b.confirmGift(gift));
  }

  /** Note d'un juré : validée par le moteur, puis enregistrée (un juré peut corriger jusqu'au résultat). */
  async submitJuryScore(id: string, jurorId: string, scoreA: number, scoreB: number): Promise<void> {
    const live = this.get(id);
    live.battle.submitJuryScore(jurorId, scoreA, scoreB);
    try {
      await this.repository.saveJuryScore(id, live.battle.currentRound, jurorId, scoreA, scoreB, this.clock.now());
    } catch (error) {
      console.error(`Note du juré ${jurorId} non enregistrée (bataille ${id})`, error);
      throw new ServiceUnavailableException("Note non enregistrée : la base ne répond pas, renvoyer la note.");
    }
  }

  // ---------------------------------------------------------------- actions des spectateurs

  markWatching(id: string, userId: string, side: Side): boolean {
    return this.get(id).battle.markWatching(userId, side);
  }

  /**
   * Le moteur décide (règles et doublons en mémoire, sans attente), puis la base confirme : ses
   * contraintes d'unicité sont le dernier mot. Si l'écriture échoue, le vote est retiré du moteur.
   */
  async submitVote(id: string, voter: Voter, side: Side): Promise<VoteAck> {
    const live = this.get(id);
    const result = live.battle.submitVote(voter, side);
    if (!result.accepted) return result;
    const write = this.repository.insertVote(id, live.battle.currentRound, voter, side, this.clock.now());
    live.pendingVotes.add(write);
    try {
      await write;
      return { accepted: true };
    } catch (error) {
      live.battle.withdrawVote(voter);
      if (isUniqueViolation(error)) {
        const constraint = (error as { constraint?: string }).constraint;
        return { accepted: false, reason: constraint === "votes_one_per_device" ? "DEVICE_ALREADY_VOTED" : "ALREADY_VOTED" };
      }
      console.error(`Vote non enregistré (bataille ${id})`, error);
      return { accepted: false, reason: "RETRY" };
    } finally {
      live.pendingVotes.delete(write);
    }
  }

  /** Coup de tambour : énergie seulement. Il peut ouvrir un palier de l'arène (événement officiel). */
  drum(id: string, userId: string, side: Side): void {
    const live = this.get(id);
    live.battle.drum(userId, side);
    void this.flush(id, live).catch(() => undefined);
  }

  // ---------------------------------------------------------------- lecture

  async eventsAfter(id: string, seq: number): Promise<OfficialEvent[] | null> {
    if (!this.live.has(id) && !(await this.repository.battleExists(id))) return null;
    return this.repository.eventsAfter(id, seq);
  }

  // ---------------------------------------------------------------- minuteur

  /** Ferme les votes arrivés à échéance, réessaie les écritures en attente, diffuse l'énergie. */
  async tick(): Promise<void> {
    if (this.ticking) return;
    this.ticking = true;
    try {
      for (const [id, live] of this.live) {
        const { battle } = live;
        if (battle.currentStatus !== "LIVE") continue;
        battle.closeVoteIfDue();
        try {
          await this.flush(id, live);
        } catch {
          continue; // déjà journalisé ; nouvel essai au prochain passage
        }
        this.broadcasts.next({ battleId: id, event: battle.energyTick() });
      }
    } finally {
      this.ticking = false;
    }
  }

  // ---------------------------------------------------------------- outils

  /**
   * Exécute une commande du moteur puis enregistre et diffuse ses événements. Les votes encore en
   * cours d'écriture sont attendus d'abord : un résultat ou un rejeu de manche les voit tous.
   */
  private async command<T>(id: string, run: (battle: Battle) => T): Promise<T> {
    const live = this.get(id);
    await this.waitForVotes(live);
    const result = run(live.battle);
    try {
      await this.flush(id, live);
    } catch {
      throw new ServiceUnavailableException("Commande appliquée mais pas encore enregistrée : la base ne répond pas, nouvel essai automatique.");
    }
    return result;
  }

  private async waitForVotes(live: LiveBattle): Promise<void> {
    while (live.pendingVotes.size > 0) await Promise.allSettled([...live.pendingVotes]);
  }

  private flush(id: string, live: LiveBattle): Promise<void> {
    const next = live.flushing.then(async () => {
      const pending = live.battle.eventsAfter(live.persistedSeq);
      if (pending.length === 0) return;
      try {
        await this.repository.appendEvents(id, pending);
      } catch (error) {
        console.error(`Événements ${pending[0]?.seq}..${pending.at(-1)?.seq} non enregistrés (bataille ${id})`, error);
        throw error;
      }
      live.persistedSeq = pending.at(-1)?.seq ?? live.persistedSeq;
      for (const event of pending) this.broadcasts.next({ battleId: id, event });
    });
    live.flushing = next.catch(() => undefined);
    return next;
  }

  private get(id: string): LiveBattle {
    const live = this.live.get(id);
    if (!live) throw new NotFoundException(`Bataille inconnue ou terminée : ${id}`);
    return live;
  }
}
