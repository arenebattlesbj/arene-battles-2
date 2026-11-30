import type { Side } from "@arene/contracts";
import { Inject, Injectable, NotFoundException } from "@nestjs/common";
import { RuleViolation } from "../battle/errors.ts";
import { CLOCK, type Clock } from "../clock.ts";
import { isUniqueViolation } from "../db/database.ts";
import {
  calculateTournamentFinances,
  evaluateRecordedVote,
  generateBracketMatches,
  nextBracketSlot,
  RECORDED_DUEL_DEFAULT_HOURS,
  resolveMatchOutcome,
  validateTournamentConfig,
  type OrganizerType,
  type RecordedVoteCandidate,
  type RecordedVoteResult,
  type SlotsCount,
  type TournamentFinanceSummary,
} from "./tournament.ts";
import {
  TournamentRepository,
  type TournamentEntryRow,
  type TournamentMatchRow,
  type TournamentRow,
} from "./tournament.repository.ts";

export interface PublicTournamentDetail {
  tournament: Omit<TournamentRow, "areneCommissionBps" | "b2bPackageFcfa">;
  prizePoolFcfa: number;
  entries: TournamentEntryRow[];
  matches: TournamentMatchRow[];
}

export interface RegieTournamentDetail {
  tournament: TournamentRow;
  finances: TournamentFinanceSummary;
  entries: TournamentEntryRow[];
  matches: TournamentMatchRow[];
}

@Injectable()
export class TournamentService {
  private readonly repository: TournamentRepository;
  private readonly clock: Clock;

  constructor(repository: TournamentRepository, @Inject(CLOCK) clock: Clock) {
    this.repository = repository;
    this.clock = clock;
  }

  async createTournament(input: {
    title: string;
    category: string;
    organizerName?: string;
    organizerType?: OrganizerType;
    slotsCount: SlotsCount;
    entryFeeFcfa: number;
    guaranteedPrizeFcfa: number;
    areneCommissionBps?: number;
    b2bPackageFcfa?: number;
    startsAt?: string | null;
  }): Promise<TournamentRow> {
    const areneCommissionBps = input.areneCommissionBps ?? 2500;
    const b2bPackageFcfa = input.b2bPackageFcfa ?? 0;
    validateTournamentConfig({
      slotsCount: input.slotsCount,
      entryFeeFcfa: input.entryFeeFcfa,
      guaranteedPrizeFcfa: input.guaranteedPrizeFcfa,
      areneCommissionBps,
      b2bPackageFcfa,
    });

    return this.repository.createTournament({
      title: input.title.trim(),
      category: input.category.trim(),
      organizerName: (input.organizerName ?? "Arène").trim(),
      organizerType: input.organizerType ?? "ARENE",
      slotsCount: input.slotsCount,
      entryFeeFcfa: input.entryFeeFcfa,
      guaranteedPrizeFcfa: input.guaranteedPrizeFcfa,
      areneCommissionBps,
      b2bPackageFcfa,
      startsAt: input.startsAt ?? null,
    });
  }

  listTournaments(): Promise<TournamentRow[]> {
    return this.repository.listTournaments();
  }

  async getPublicBracket(tournamentId: string): Promise<PublicTournamentDetail> {
    const tournament = await this.requireTournament(tournamentId);
    const [entries, matches] = await Promise.all([
      this.repository.listEntries(tournamentId),
      this.repository.listMatches(tournamentId),
    ]);

    const validatedCount = entries.filter((e) =>
      ["VALIDATED", "ELIMINATED", "CHAMPION"].includes(e.entryStatus),
    ).length;

    const finances = calculateTournamentFinances(
      {
        slotsCount: tournament.slotsCount,
        entryFeeFcfa: tournament.entryFeeFcfa,
        guaranteedPrizeFcfa: tournament.guaranteedPrizeFcfa,
        areneCommissionBps: tournament.areneCommissionBps,
        b2bPackageFcfa: tournament.b2bPackageFcfa,
      },
      validatedCount,
    );

    const { areneCommissionBps: _c, b2bPackageFcfa: _b, ...publicTournament } = tournament;
    return {
      tournament: publicTournament,
      prizePoolFcfa: finances.totalPrizePoolFcfa,
      entries,
      matches,
    };
  }

  async getRegieSummary(tournamentId: string): Promise<RegieTournamentDetail> {
    const tournament = await this.requireTournament(tournamentId);
    const [entries, matches] = await Promise.all([
      this.repository.listEntries(tournamentId),
      this.repository.listMatches(tournamentId),
    ]);
    const paidOrValidated = entries.filter((e) =>
      ["PAID", "VALIDATED", "ELIMINATED", "CHAMPION"].includes(e.entryStatus),
    ).length;

    const finances = calculateTournamentFinances(
      {
        slotsCount: tournament.slotsCount,
        entryFeeFcfa: tournament.entryFeeFcfa,
        guaranteedPrizeFcfa: tournament.guaranteedPrizeFcfa,
        areneCommissionBps: tournament.areneCommissionBps,
        b2bPackageFcfa: tournament.b2bPackageFcfa,
      },
      paidOrValidated,
    );

    return { tournament, finances, entries, matches };
  }

  async registerCandidate(
    tournamentId: string,
    userId: string,
    input: { displayName: string; videoUrl?: string | null },
  ): Promise<TournamentEntryRow> {
    const tournament = await this.requireTournament(tournamentId);
    if (tournament.status !== "REGISTRATION") {
      throw new RuleViolation("REGISTRATION_CLOSED", "Les inscriptions pour ce tournoi sont fermées.");
    }
    return this.repository.upsertEntry({
      tournamentId,
      userId,
      displayName: input.displayName.trim(),
      videoUrl: input.videoUrl?.trim() ?? null,
      entryStatus: tournament.entryFeeFcfa === 0 ? "PAID" : "PENDING",
    });
  }

  async validateEntry(tournamentId: string, entryId: string, seed?: number): Promise<TournamentEntryRow> {
    await this.requireTournament(tournamentId);
    const updated = await this.repository.validateEntry(tournamentId, entryId, seed ?? null);
    if (!updated) throw new NotFoundException("Candidature introuvable dans ce tournoi.");
    return updated;
  }

  async startBracket(tournamentId: string): Promise<{ matches: TournamentMatchRow[] }> {
    const tournament = await this.requireTournament(tournamentId);
    if (tournament.status !== "REGISTRATION") {
      throw new RuleViolation("TOURNAMENT_ALREADY_STARTED", "Ce tournoi a déjà démarré ou est terminé.");
    }

    const entries = await this.repository.listEntries(tournamentId);
    const validated = entries.filter((e) => e.entryStatus === "VALIDATED");
    if (validated.length !== tournament.slotsCount) {
      throw new RuleViolation(
        "BRACKET_INCOMPLETE",
        `Il faut ${tournament.slotsCount} candidats validés pour lancer le tableau (${validated.length} prêts).`,
      );
    }

    const seeded = validated.map((entry, idx) => ({
      entry,
      seed: entry.seed ?? idx + 1,
    }));
    const bracket = generateBracketMatches(
      tournament.slotsCount,
      seeded.map(({ entry, seed }) => ({
        userId: entry.userId,
        displayName: entry.displayName,
        videoUrl: entry.videoUrl,
        seed,
      })),
    );

    const voteClosesAt = new Date(this.clock.now().getTime() + RECORDED_DUEL_DEFAULT_HOURS * 3_600_000);
    await this.repository.persistBracketLaunch(
      tournamentId,
      seeded.map(({ entry, seed }) => ({ id: entry.id, seed })),
      bracket,
      voteClosesAt,
    );

    return { matches: await this.repository.listMatches(tournamentId) };
  }

  async voteRecordedMatch(
    tournamentId: string,
    matchId: string,
    voter: RecordedVoteCandidate,
    side: Side,
  ): Promise<RecordedVoteResult & { votesA?: number; votesB?: number }> {
    const match = await this.repository.findMatch(tournamentId, matchId);
    if (!match) throw new NotFoundException("Duel de tournoi introuvable.");

    const precheck = evaluateRecordedVote(match, voter, new Set(), new Set());
    if (!precheck.accepted) return precheck;

    try {
      const counts = await this.repository.insertRecordedVote(
        matchId,
        voter.userId,
        voter.deviceId,
        side,
        this.clock.now(),
      );
      return { accepted: true, ...counts };
    } catch (error) {
      if (isUniqueViolation(error)) {
        const constraint = (error as { constraint?: string }).constraint;
        return {
          accepted: false,
          reason: constraint === "tournament_votes_one_per_device" ? "DEVICE_ALREADY_VOTED" : "ALREADY_VOTED",
        };
      }
      throw error;
    }
  }

  async revealMatch(
    tournamentId: string,
    matchId: string,
    tiebreakWinnerSide?: Side,
  ): Promise<{ winnerSide: Side; winnerUserId: string; tournamentEnded: boolean }> {
    const tournament = await this.requireTournament(tournamentId);
    const match = await this.repository.findMatch(tournamentId, matchId);
    if (!match) throw new NotFoundException("Duel de tournoi introuvable.");

    const outcome = resolveMatchOutcome(match, tiebreakWinnerSide);
    const nextSlot = nextBracketSlot(tournament.slotsCount, match.roundNumber, match.matchOrder);
    const winnerVideoUrl = outcome.winnerSide === "A" ? match.videoAUrl : match.videoBUrl;
    const now = this.clock.now();
    const nextVoteClosesAt = new Date(now.getTime() + RECORDED_DUEL_DEFAULT_HOURS * 3_600_000);

    await this.repository.applyMatchReveal({
      tournamentId,
      matchId,
      winnerSide: outcome.winnerSide,
      winnerUserId: outcome.winnerUserId,
      loserUserId: outcome.loserUserId,
      winnerVideoUrl,
      revealedAt: now,
      nextSlot,
      nextVoteClosesAt,
    });

    return {
      winnerSide: outcome.winnerSide,
      winnerUserId: outcome.winnerUserId,
      tournamentEnded: nextSlot === null,
    };
  }

  async linkLiveBattle(tournamentId: string, matchId: string, battleId: string): Promise<void> {
    const match = await this.repository.findMatch(tournamentId, matchId);
    if (!match) throw new NotFoundException("Duel de tournoi introuvable.");
    await this.repository.attachLiveBattle(matchId, battleId);
  }

  private async requireTournament(id: string): Promise<TournamentRow> {
    const tournament = await this.repository.findTournament(id);
    if (!tournament) throw new NotFoundException(`Tournoi introuvable : ${id}`);
    return tournament;
  }
}
