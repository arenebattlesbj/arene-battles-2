import { Module } from "@nestjs/common";
import { CONFIG, type AppConfig } from "../config.ts";
import {
  AccountSecurityController,
  AuthController,
  CreatorVerificationAdminController,
  MeController,
} from "./auth.controller.ts";
import { AuthGuard, AuthRateLimitGuard, RegieAuthGuard, RolesGuard } from "./auth.guards.ts";
import { AuthRepository } from "./auth.repository.ts";
import { AuthService } from "./auth.service.ts";
import { IDENTITY_VERIFIER, SocialIdentityVerifier } from "./identity-verifier.ts";
import { ConsoleMailer, MAILER, UnavailableMailer } from "./mailer.ts";

@Module({
  controllers: [AuthController, MeController, AccountSecurityController, CreatorVerificationAdminController],
  providers: [
    AuthRepository,
    AuthService,
    AuthGuard,
    RolesGuard,
    RegieAuthGuard,
    AuthRateLimitGuard,
    {
      provide: MAILER,
      useFactory: (config: AppConfig) =>
        config.nodeEnv === "development" || config.nodeEnv === "test" ? new ConsoleMailer() : new UnavailableMailer(),
      inject: [CONFIG],
    },
    { provide: IDENTITY_VERIFIER, useClass: SocialIdentityVerifier },
  ],
  exports: [AuthService, RegieAuthGuard],
})
export class AuthModule {}
