import { Inject, Injectable, UnauthorizedException, type CanActivate, type ExecutionContext } from "@nestjs/common";
import { timingSafeEqual } from "node:crypto";
import { CONFIG, type AppConfig } from "./config.ts";

/**
 * Commandes de la régie : jeton partagé `Authorization: Bearer <REGIE_TOKEN>`.
 * Sans jeton configuré, tout est refusé. À remplacer par les comptes de la régie (rôles) au sprint 3.
 */
@Injectable()
export class RegieGuard implements CanActivate {
  private readonly expected: Buffer;

  constructor(@Inject(CONFIG) config: AppConfig) {
    this.expected = Buffer.from(config.regieToken);
  }

  canActivate(context: ExecutionContext): boolean {
    const header = context.switchToHttp().getRequest<{ headers: { authorization?: string } }>().headers.authorization ?? "";
    const given = Buffer.from(header.startsWith("Bearer ") ? header.slice(7) : "");
    if (this.expected.length === 0 || given.length !== this.expected.length || !timingSafeEqual(given, this.expected)) {
      throw new UnauthorizedException("Commande réservée à la régie.");
    }
    return true;
  }
}
