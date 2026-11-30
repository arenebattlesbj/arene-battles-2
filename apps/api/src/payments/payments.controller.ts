import type { Side } from "@arene/contracts";
import {
  BadRequestException,
  Body,
  Controller,
  Get,
  Headers,
  HttpCode,
  Param,
  ParseUUIDPipe,
  Post,
  Req,
  UseGuards,
} from "@nestjs/common";
import { IsIn, IsInt, IsOptional, IsString, IsUUID, Length, Min } from "class-validator";
import { AuthGuard, CurrentIdentity, RegieAccess } from "../auth/auth.guards.ts";
import type { AuthenticatedIdentity } from "../auth/auth.service.ts";
import { GIFT_CATALOG, TOPUP_PACKS, type PaymentPurpose } from "./payments.ts";
import { PaymentsService } from "./payments.service.ts";

const PROVIDERS = ["FEDAPAY", "KKIAPAY"] as const;
const PURPOSES: PaymentPurpose[] = ["WALLET_TOPUP", "TOURNAMENT_ENTRY", "B2B_PACKAGE"];
const SIDES: Side[] = ["A", "B"];

class CreateCheckoutDto {
  @IsString() @Length(8, 100) idempotencyKey!: string;
  @IsIn(PROVIDERS) provider!: "FEDAPAY" | "KKIAPAY";
  @IsIn(PURPOSES) purpose!: PaymentPurpose;
  @IsString() @Length(8, 20) phoneNumber!: string;
  @IsOptional() @IsString() @Length(2, 40) packCode?: string;
  @IsOptional() @IsUUID() tournamentId?: string;
  @IsOptional() @IsInt() @Min(1000) amountFcfa?: number;
}

class SendGiftDto {
  @IsString() @Length(8, 100) idempotencyKey!: string;
  @IsString() @Length(1, 80) battleId!: string;
  @IsIn(SIDES) side!: Side;
  @IsString() @Length(1, 80) recipientUserId!: string;
  @IsString() @Length(1, 80) donorName!: string;
  @IsString() @Length(2, 40) itemCode!: string;
}

interface RawBodyRequest {
  rawBody?: Buffer;
}

@Controller("payments")
export class PaymentsController {
  private readonly payments: PaymentsService;

  constructor(payments: PaymentsService) {
    this.payments = payments;
  }

  @Get("catalog")
  catalog() {
    return {
      currency: "FCFA",
      topupPacks: TOPUP_PACKS,
      gifts: GIFT_CATALOG,
    };
  }

  @Get("wallet")
  @UseGuards(AuthGuard)
  wallet(@CurrentIdentity() identity: AuthenticatedIdentity) {
    return this.payments.getWalletSummary(identity.userId);
  }

  @Post("checkout")
  @UseGuards(AuthGuard)
  checkout(@CurrentIdentity() identity: AuthenticatedIdentity, @Body() body: CreateCheckoutDto) {
    return this.payments.createCheckout(identity.userId, body);
  }

  @Post("gifts")
  @UseGuards(AuthGuard)
  sendGift(@CurrentIdentity() identity: AuthenticatedIdentity, @Body() body: SendGiftDto) {
    return this.payments.sendBattleGift(identity.userId, body);
  }

  @Post("webhooks/:provider")
  @HttpCode(200)
  webhook(
    @Param("provider") providerParam: string,
    @Req() request: RawBodyRequest,
    @Headers("x-fedapay-signature") fedapaySig: string | undefined,
    @Headers("x-kkiapay-signature") kkiapaySig: string | undefined,
    @Headers("x-kkiapay-secret") kkiapaySecretHeader: string | undefined,
    @Body() payload: Record<string, unknown>,
  ) {
    const normalized = providerParam.toUpperCase();
    if (normalized !== "FEDAPAY" && normalized !== "KKIAPAY") {
      throw new BadRequestException("Fournisseur Mobile Money inconnu.");
    }
    const rawBody = request.rawBody ? request.rawBody.toString("utf8") : JSON.stringify(payload);
    const signature = normalized === "FEDAPAY" ? fedapaySig : (kkiapaySig ?? kkiapaySecretHeader);
    return this.payments.handleWebhook(normalized, rawBody, signature, payload);
  }

  @Post("sandbox/:id/confirm")
  @RegieAccess()
  confirmSandbox(@Param("id", ParseUUIDPipe) id: string) {
    return this.payments.confirmSandboxPayment(id);
  }

  @Get("regie/summary")
  @RegieAccess()
  regieSummary() {
    return this.payments.getRevenueSummary();
  }
}
