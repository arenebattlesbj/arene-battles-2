import type { Side } from "@arene/contracts";
import { Body, Controller, Get, Param, ParseUUIDPipe, Post, UseGuards } from "@nestjs/common";
import { IsIn, IsInt, IsOptional, IsString, IsUrl, Length, Max, Min } from "class-validator";
import { AuthGuard, CurrentIdentity, RegieAccess } from "../auth/auth.guards.ts";
import type { AuthenticatedIdentity } from "../auth/auth.service.ts";
import type { OrganizerType, SlotsCount } from "./tournament.ts";
import { TournamentService } from "./tournament.service.ts";

const SLOTS: SlotsCount[] = [8, 16];
const ORGANIZER_TYPES: OrganizerType[] = ["ARENE", "B2B_PARTNER"];
const SIDES: Side[] = ["A", "B"];

class CreateTournamentDto {
  @IsString() @Length(3, 120) title!: string;
  @IsString() @Length(2, 60) category!: string;
  @IsOptional() @IsString() @Length(1, 80) organizerName?: string;
  @IsOptional() @IsIn(ORGANIZER_TYPES) organizerType?: OrganizerType;
  @IsIn(SLOTS) slotsCount!: SlotsCount;
  @IsInt() @Min(0) entryFeeFcfa!: number;
  @IsInt() @Min(0) guaranteedPrizeFcfa!: number;
  @IsOptional() @IsInt() @Min(0) @Max(5000) areneCommissionBps?: number;
  @IsOptional() @IsInt() @Min(0) b2bPackageFcfa?: number;
  @IsOptional() @IsString() startsAt?: string;
}

class RegisterCandidateDto {
  @IsString() @Length(1, 80) displayName!: string;
  @IsOptional() @IsUrl({ protocols: ["https"], require_protocol: true }) videoUrl?: string;
}

class ValidateEntryDto {
  @IsOptional() @IsInt() @Min(1) @Max(16) seed?: number;
}

class RecordedVoteDto {
  @IsIn(SIDES) side!: Side;
}

class RevealMatchDto {
  @IsOptional() @IsIn(SIDES) tiebreakWinnerSide?: Side;
}

class LinkBattleDto {
  @IsString() @Length(1, 80) battleId!: string;
}

@Controller("tournaments")
export class TournamentController {
  private readonly tournaments: TournamentService;

  constructor(tournaments: TournamentService) {
    this.tournaments = tournaments;
  }

  @Get()
  list() {
    return this.tournaments.listTournaments();
  }

  @Get(":id")
  bracket(@Param("id", ParseUUIDPipe) id: string) {
    return this.tournaments.getPublicBracket(id);
  }

  @Get(":id/regie")
  @RegieAccess()
  regieSummary(@Param("id", ParseUUIDPipe) id: string) {
    return this.tournaments.getRegieSummary(id);
  }

  @Post()
  @RegieAccess()
  create(@Body() body: CreateTournamentDto) {
    return this.tournaments.createTournament({ ...body });
  }

  @Post(":id/entries")
  @UseGuards(AuthGuard)
  register(
    @Param("id", ParseUUIDPipe) id: string,
    @CurrentIdentity() identity: AuthenticatedIdentity,
    @Body() body: RegisterCandidateDto,
  ) {
    return this.tournaments.registerCandidate(id, identity.userId, body);
  }

  @Post(":id/entries/:entryId/validate")
  @RegieAccess()
  validateEntry(
    @Param("id", ParseUUIDPipe) id: string,
    @Param("entryId", ParseUUIDPipe) entryId: string,
    @Body() body: ValidateEntryDto,
  ) {
    return this.tournaments.validateEntry(id, entryId, body.seed);
  }

  @Post(":id/start")
  @RegieAccess()
  start(@Param("id", ParseUUIDPipe) id: string) {
    return this.tournaments.startBracket(id);
  }

  @Post(":id/matches/:matchId/vote")
  @UseGuards(AuthGuard)
  vote(
    @Param("id", ParseUUIDPipe) id: string,
    @Param("matchId", ParseUUIDPipe) matchId: string,
    @CurrentIdentity() identity: AuthenticatedIdentity,
    @Body() body: RecordedVoteDto,
  ) {
    return this.tournaments.voteRecordedMatch(
      id,
      matchId,
      {
        userId: identity.userId,
        deviceId: identity.deviceId,
        accountVerified: identity.accountVerified,
      },
      body.side,
    );
  }

  @Post(":id/matches/:matchId/reveal")
  @RegieAccess()
  reveal(
    @Param("id", ParseUUIDPipe) id: string,
    @Param("matchId", ParseUUIDPipe) matchId: string,
    @Body() body: RevealMatchDto,
  ) {
    return this.tournaments.revealMatch(id, matchId, body.tiebreakWinnerSide);
  }

  @Post(":id/matches/:matchId/live-battle")
  @RegieAccess()
  attachLiveBattle(
    @Param("id", ParseUUIDPipe) id: string,
    @Param("matchId", ParseUUIDPipe) matchId: string,
    @Body() body: LinkBattleDto,
  ) {
    return this.tournaments.linkLiveBattle(id, matchId, body.battleId);
  }
}
