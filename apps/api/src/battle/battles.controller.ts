import type { GiftTier, Moment, OfficialEvent, Side } from "@arene/contracts";
import { Body, Controller, Get, HttpCode, NotFoundException, Param, ParseIntPipe, Post, Query, DefaultValuePipe } from "@nestjs/common";
import { ArrayMaxSize, ArrayMinSize, IsArray, IsIn, IsInt, IsOptional, IsString, Length, Max, Min, ValidateIf } from "class-validator";
import { RegieAccess } from "../auth/auth.guards.ts";
import { BattlesService } from "./battles.service.ts";

const SIDES: Side[] = ["A", "B"];
const MOMENTS: Moment[] = ["CREATORS_ENTRANCE", "FINAL_COUNTDOWN", "TRUTH"];
const GIFT_TIERS: GiftTier[] = ["STANDARD", "RARE", "LEGENDARY"];

class CreateBattleDto {
  @IsString() @Length(1, 64) creatorA!: string;
  @IsString() @Length(1, 64) creatorB!: string;
  @IsOptional()
  @IsArray()
  @ArrayMaxSize(3)
  @ValidateIf((body: CreateBattleDto) => !Array.isArray(body.jurors) || body.jurors.length > 0)
  @ArrayMinSize(2)
  @IsString({ each: true })
  jurors: string[] = [];
  @IsInt() @Min(1) finalTierMinSupporters!: number;
}

class SideDto {
  @IsIn(SIDES) side!: Side;
}

class JuryScoreDto {
  @IsString() jurorId!: string;
  @IsInt() @Min(0) @Max(10) scoreA!: number;
  @IsInt() @Min(0) @Max(10) scoreB!: number;
}

class PauseDto {
  @IsString() @Length(1, 200) reason!: string;
}

class MomentDto {
  @IsIn(MOMENTS) moment!: Moment;
}

class GiftDto {
  @IsString() giftId!: string;
  @IsIn(SIDES) side!: Side;
  @IsString() donorId!: string;
  @IsString() donorName!: string;
  @IsString() itemCode!: string;
  @IsIn(GIFT_TIERS) giftTier!: GiftTier;
  @IsInt() @Min(0) energyGain!: number;
}

/**
 * Commandes de la régie, une route par décision. Le moteur vérifie le règlement (409 sinon) ; la
 * réponse arrive aussi à tous les écrans sous forme d'événements officiels.
 */
@Controller("battles")
export class BattlesController {
  private readonly battles: BattlesService;

  constructor(battles: BattlesService) {
    this.battles = battles;
  }

  @Post()
  @RegieAccess()
  async create(@Body() body: CreateBattleDto): Promise<{ id: string }> {
    const id = await this.battles.create({
      creators: { A: body.creatorA, B: body.creatorB },
      jurors: body.jurors ?? [],
      finalTierMinSupporters: body.finalTierMinSupporters,
    });
    return { id };
  }

  @Post(":id/preparation") @HttpCode(204) @RegieAccess()
  openPreparation(@Param("id") id: string) {
    return this.battles.openPreparation(id);
  }

  @Post(":id/start") @HttpCode(204) @RegieAccess()
  start(@Param("id") id: string) {
    return this.battles.start(id);
  }

  @Post(":id/rounds") @HttpCode(204) @RegieAccess()
  startRound(@Param("id") id: string) {
    return this.battles.startRound(id);
  }

  @Post(":id/performances") @HttpCode(204) @RegieAccess()
  startPerformance(@Param("id") id: string, @Body() body: SideDto) {
    return this.battles.startPerformance(id, body.side);
  }

  @Post(":id/vote/open") @HttpCode(204) @RegieAccess()
  openVote(@Param("id") id: string) {
    return this.battles.openVote(id);
  }

  /** En attendant les comptes des jurés, la régie saisit leurs notes. */
  @Post(":id/jury") @HttpCode(204) @RegieAccess()
  submitJuryScore(@Param("id") id: string, @Body() body: JuryScoreDto) {
    return this.battles.submitJuryScore(id, body.jurorId, body.scoreA, body.scoreB);
  }

  @Post(":id/reveal") @RegieAccess()
  reveal(@Param("id") id: string) {
    return this.battles.reveal(id);
  }

  @Post(":id/pause") @HttpCode(204) @RegieAccess()
  pause(@Param("id") id: string, @Body() body: PauseDto) {
    return this.battles.pause(id, body.reason);
  }

  @Post(":id/resume") @HttpCode(204) @RegieAccess()
  resume(@Param("id") id: string) {
    return this.battles.resume(id);
  }

  @Post(":id/replay") @HttpCode(204) @RegieAccess()
  replay(@Param("id") id: string) {
    return this.battles.replay(id);
  }

  @Post(":id/moments") @RegieAccess()
  triggerMoment(@Param("id") id: string, @Body() body: MomentDto) {
    return this.battles.triggerMoment(id, body.moment);
  }

  @Post(":id/end") @RegieAccess()
  end(@Param("id") id: string) {
    return this.battles.end(id);
  }

  /** Outil de développement : simule un cadeau déjà payé, en attendant la boutique (sprint 4). */
  @Post(":id/gifts") @RegieAccess()
  confirmGift(@Param("id") id: string, @Body() body: GiftDto) {
    return this.battles.confirmGift(id, { ...body });
  }

  /** Journal officiel après `after` : resynchronisation d'un écran qui a raté des numéros. */
  @Get(":id/events")
  async events(@Param("id") id: string, @Query("after", new DefaultValuePipe(0), ParseIntPipe) after: number): Promise<OfficialEvent[]> {
    const events = await this.battles.eventsAfter(id, after);
    if (!events) throw new NotFoundException(`Bataille inconnue : ${id}`);
    return events;
  }
}
