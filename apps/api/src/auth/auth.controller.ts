import { Transform } from "class-transformer";
import {
  BadRequestException,
  Body,
  Controller,
  Delete,
  Get,
  HttpCode,
  Param,
  Patch,
  Post,
  Req,
  UseGuards,
} from "@nestjs/common";
import {
  IsEmail,
  IsArray,
  ArrayMaxSize,
  ArrayMinSize,
  IsBoolean,
  IsIn,
  IsInt,
  IsOptional,
  IsString,
  Length,
  Matches,
  Max,
  MaxLength,
  Min,
  MinLength,
} from "class-validator";
import { AuthGuard, AuthRateLimitGuard, CurrentIdentity, Roles, RolesGuard } from "./auth.guards.ts";
import { AuthService, type AuthenticatedIdentity } from "./auth.service.ts";
import type { IdentityProvider } from "./auth.repository.ts";

class RegisterDto {
  @Transform(({ value }) => (typeof value === "string" ? value.trim().toLowerCase() : value))
  @IsEmail() @MaxLength(254) email!: string;
  @IsString() @MinLength(8) @MaxLength(128) password!: string;
  @IsString() @Length(3, 24) pseudo!: string;
  @IsOptional() @IsString() @Length(7, 16) phone?: string;
  @IsString() @Length(8, 200) deviceKey!: string;
}

class VerificationDto {
  @Transform(({ value }) => (typeof value === "string" ? value.trim().toLowerCase() : value))
  @IsEmail() @MaxLength(254) email!: string;
  @IsString() @Matches(/^\d{6}$/u) code!: string;
}

class LoginDto {
  @IsString() @Length(1, 254) identifier!: string;
  @IsString() @MinLength(1) @MaxLength(128) password!: string;
  @IsString() @Length(8, 200) deviceKey!: string;
  @IsOptional() @IsString() @IsIn(["android", "ios", "web"]) platform?: string;
  @IsOptional() @IsString() @MaxLength(80) deviceName?: string;
}

class LoginChallengeDto {
  @IsString() @Matches(/^[\da-f-]{36}$/iu) challengeId!: string;
  @IsString() @Matches(/^\d{6}$/u) code!: string;
}

class SocialLoginDto {
  @IsString() @MinLength(1) @MaxLength(8192) token!: string;
  @IsString() @Length(8, 200) deviceKey!: string;
  @IsOptional() @IsString() @IsIn(["android", "ios", "web"]) platform?: string;
  @IsOptional() @IsString() @MaxLength(80) deviceName?: string;
}

class RestoreAccountDto {
  @Transform(({ value }) => (typeof value === "string" ? value.trim().toLowerCase() : value))
  @IsEmail() @MaxLength(254) email!: string;
  @IsString() @MinLength(8) @MaxLength(128) password!: string;
  @IsString() @Length(8, 200) deviceKey!: string;
  @IsOptional() @IsString() @IsIn(["android", "ios", "web"]) platform?: string;
}

class ReauthenticationDto {
  @IsOptional() @IsString() @MaxLength(128) password?: string;
  @IsOptional() @IsString() @Matches(/^\d{6}$/u) confirmationCode?: string;
}

class EmailChangeDto extends ReauthenticationDto {
  @Transform(({ value }) => (typeof value === "string" ? value.trim().toLowerCase() : value))
  @IsEmail() @MaxLength(254) email!: string;
}

class CodeDto {
  @IsString() @Matches(/^\d{6}$/u) code!: string;
}

class PhoneDto {
  @IsOptional() @IsString() @Matches(/^\+[1-9]\d{6,14}$/u) phone?: string | null;
}

class PasswordChangeDto extends ReauthenticationDto {
  @IsString() @MinLength(8) @MaxLength(128) newPassword!: string;
}

class TwoFactorDto extends ReauthenticationDto {
  @IsBoolean() enabled!: boolean;
}

class IdentityLinkDto extends ReauthenticationDto {
  @IsString() @MinLength(1) @MaxLength(8192) token!: string;
}

class CreatorVerificationDto {
  @IsArray() @ArrayMinSize(1) @ArrayMaxSize(5) @IsString({ each: true }) @MaxLength(300, { each: true }) socialLinks!: string[];
  @IsInt() @Min(0) @Max(100000000) followerCount!: number;
  @IsString() @Length(1, 500) presentation!: string;
}

class CreatorDecisionDto {
  @IsIn(["verified", "refused"]) decision!: "verified" | "refused";
  @IsOptional() @IsString() @MaxLength(500) refusalReason?: string;
}

class DeleteAccountDto extends ReauthenticationDto {
  @IsString() @Length(3, 24) pseudo!: string;
}

class RefreshDto {
  @IsString() @MinLength(1) @MaxLength(256) refreshToken!: string;
  @IsString() @Length(8, 200) deviceKey!: string;
}

class LogoutDto {
  @IsString() @MinLength(1) @MaxLength(256) refreshToken!: string;
}

class ForgotPasswordDto {
  @Transform(({ value }) => (typeof value === "string" ? value.trim().toLowerCase() : value))
  @IsEmail() @MaxLength(254) email!: string;
}

class ResetPasswordDto extends ForgotPasswordDto {
  @IsString() @Matches(/^\d{6}$/u) code!: string;
  @IsString() @MinLength(8) @MaxLength(128) newPassword!: string;
}

@Controller("auth")
@UseGuards(AuthRateLimitGuard)
export class AuthController {
  private readonly auth: AuthService;

  constructor(auth: AuthService) {
    this.auth = auth;
  }

  @Post("inscription")
  @HttpCode(202)
  async register(@Body() body: RegisterDto): Promise<{ message: string }> {
    await this.auth.register(body);
    return { message: "Un code de vérification a été envoyé." };
  }

  @Post("verification")
  async verify(@Body() body: VerificationDto) {
    return this.auth.verifyEmail(body.email, body.code);
  }

  @Post("connexion")
  async login(
    @Body() body: LoginDto,
    @Req() request: { ip?: string; socket: { remoteAddress?: string } },
  ) {
    return this.auth.login(
      body.identifier,
      body.password,
      body.deviceKey,
      body.platform ?? "unknown",
      request.ip ?? request.socket.remoteAddress ?? "unknown",
      body.deviceName,
    );
  }

  @Post("google")
  async google(@Body() body: SocialLoginDto) {
    return this.auth.loginWithGoogle(body.token, body.deviceKey, body.platform ?? "unknown", body.deviceName);
  }

  @Post("facebook")
  async facebook(@Body() body: SocialLoginDto) {
    return this.auth.loginWithFacebook(body.token, body.deviceKey, body.platform ?? "unknown", body.deviceName);
  }

  @Post("connexion/verification")
  async verifyLoginChallenge(@Body() body: LoginChallengeDto) {
    return this.auth.verifyLoginChallenge(body.challengeId, body.code);
  }

  @Post("restaurer")
  async restoreAccount(@Body() body: RestoreAccountDto) {
    return this.auth.restoreAccount(body.email, body.password, body.deviceKey, body.platform ?? "unknown");
  }

  @Post("renouveler")
  async refresh(@Body() body: RefreshDto) {
    return this.auth.rotate(body.refreshToken, body.deviceKey);
  }

  @Post("deconnexion")
  @HttpCode(204)
  async logout(@Body() body: LogoutDto): Promise<void> {
    await this.auth.logout(body.refreshToken);
  }

  @Post("mot-de-passe-oublie")
  @HttpCode(202)
  async forgotPassword(@Body() body: ForgotPasswordDto): Promise<{ message: string }> {
    await this.auth.requestPasswordReset(body.email);
    return { message: "Si ce compte existe, un code sera envoyé." };
  }

  @Post("nouveau-mot-de-passe")
  @HttpCode(204)
  async resetPassword(@Body() body: ResetPasswordDto): Promise<void> {
    await this.auth.resetPassword(body.email, body.code, body.newPassword);
  }
}

@Controller("moi/securite")
@UseGuards(AuthGuard, AuthRateLimitGuard)
export class AccountSecurityController {
  private readonly auth: AuthService;

  constructor(auth: AuthService) {
    this.auth = auth;
  }

  @Get()
  overview(@CurrentIdentity() identity: AuthenticatedIdentity) {
    return this.auth.securityOverview(identity);
  }

  @Post("confirmation-code") @HttpCode(202)
  async confirmationCode(@CurrentIdentity() identity: AuthenticatedIdentity) {
    await this.auth.requestSecurityConfirmationCode(identity);
  }

  @Post("email/demander") @HttpCode(202)
  async startEmailChange(@CurrentIdentity() identity: AuthenticatedIdentity, @Body() body: EmailChangeDto) {
    await this.auth.startEmailChange(identity, body.email, body.password, body.confirmationCode);
  }

  @Post("email/confirmer") @HttpCode(204)
  async confirmEmailChange(@CurrentIdentity() identity: AuthenticatedIdentity, @Body() body: CodeDto) {
    await this.auth.confirmEmailChange(identity, body.code);
  }

  @Patch("telephone") @HttpCode(204)
  async updatePhone(@CurrentIdentity() identity: AuthenticatedIdentity, @Body() body: PhoneDto) {
    await this.auth.updatePhone(identity, body.phone ?? null);
  }

  @Post("mot-de-passe") @HttpCode(204)
  async changePassword(@CurrentIdentity() identity: AuthenticatedIdentity, @Body() body: PasswordChangeDto) {
    await this.auth.changePassword(identity, body.newPassword, body.password, body.confirmationCode);
  }

  @Post("comptes-lies/:provider") @HttpCode(204)
  async linkIdentity(
    @CurrentIdentity() identity: AuthenticatedIdentity,
    @Param("provider") provider: string,
    @Body() body: IdentityLinkDto,
  ) {
    await this.auth.linkIdentity(identity, parseProvider(provider), body.token, body.password, body.confirmationCode);
  }

  @Delete("comptes-lies/:provider") @HttpCode(204)
  async unlinkIdentity(
    @CurrentIdentity() identity: AuthenticatedIdentity,
    @Param("provider") provider: string,
    @Body() body: ReauthenticationDto,
  ) {
    await this.auth.unlinkIdentity(identity, parseProvider(provider), body.password, body.confirmationCode);
  }

  @Patch("deux-etapes") @HttpCode(204)
  async setTwoFactor(@CurrentIdentity() identity: AuthenticatedIdentity, @Body() body: TwoFactorDto) {
    await this.auth.setTwoFactor(identity, body.enabled, body.password, body.confirmationCode);
  }

  @Get("appareils")
  async devices(@CurrentIdentity() identity: AuthenticatedIdentity) {
    return (await this.auth.securityOverview(identity)).devices;
  }

  @Delete("appareils/:id") @HttpCode(204)
  async revokeDevice(@CurrentIdentity() identity: AuthenticatedIdentity, @Param("id") id: string) {
    await this.auth.revokeDevice(identity, id);
  }

  @Delete("appareils") @HttpCode(204)
  async revokeOtherDevices(@CurrentIdentity() identity: AuthenticatedIdentity) {
    await this.auth.revokeOtherDevices(identity);
  }

  @Get("alertes")
  async alerts(@CurrentIdentity() identity: AuthenticatedIdentity) {
    return (await this.auth.securityOverview(identity)).alerts;
  }

  @Post("alertes/:id/non-moi") @HttpCode(204)
  async reportUnknownDevice(@CurrentIdentity() identity: AuthenticatedIdentity, @Param("id") id: string) {
    await this.auth.reportUnknownDevice(identity, id);
  }

  @Post("verification-createur") @HttpCode(201)
  async requestCreatorVerification(
    @CurrentIdentity() identity: AuthenticatedIdentity,
    @Body() body: CreatorVerificationDto,
  ) {
    return this.auth.requestCreatorVerification(identity, body);
  }

  @Get("verification-createur")
  async creatorVerificationState(@CurrentIdentity() identity: AuthenticatedIdentity) {
    return (await this.auth.securityOverview(identity)).creatorVerification;
  }

  @Post("suppression/code") @HttpCode(202)
  async deletionCode(@CurrentIdentity() identity: AuthenticatedIdentity) {
    await this.auth.requestAccountDeletionCode(identity);
  }

  @Delete("compte") @HttpCode(204)
  async deleteAccount(@CurrentIdentity() identity: AuthenticatedIdentity, @Body() body: DeleteAccountDto) {
    await this.auth.deleteAccount(identity, body.pseudo, body.password, body.confirmationCode);
  }
}

@Controller("admin/createurs/verifications")
@UseGuards(AuthGuard, RolesGuard)
@Roles("admin")
export class CreatorVerificationAdminController {
  private readonly auth: AuthService;

  constructor(auth: AuthService) {
    this.auth = auth;
  }

  @Post(":id/decision") @HttpCode(204)
  async decide(
    @CurrentIdentity() identity: AuthenticatedIdentity,
    @Param("id") id: string,
    @Body() body: CreatorDecisionDto,
  ) {
    await this.auth.decideCreatorVerification(identity, id, body.decision, body.refusalReason);
  }
}

@Controller("moi")
@UseGuards(AuthGuard)
export class MeController {
  private readonly auth: AuthService;

  constructor(auth: AuthService) {
    this.auth = auth;
  }

  @Get()
  async me(@CurrentIdentity() identity: AuthenticatedIdentity) {
    return this.auth.me(identity);
  }
}

function parseProvider(provider: string): IdentityProvider {
  if (provider === "google" || provider === "facebook") return provider;
  throw new BadRequestException("Fournisseur inconnu.");
}
