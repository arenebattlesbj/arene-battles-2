import {
  applyDecorators,
  createParamDecorator,
  HttpException,
  HttpStatus,
  Inject,
  Injectable,
  SetMetadata,
  UnauthorizedException,
  UseGuards,
  type CanActivate,
  type ExecutionContext,
} from "@nestjs/common";
import { Reflector } from "@nestjs/core";
import { timingSafeEqual } from "node:crypto";
import { CONFIG, type AppConfig } from "../config.ts";
import { AuthService, type AuthenticatedIdentity } from "./auth.service.ts";

const REQUIRED_ROLES = Symbol("REQUIRED_ROLES");

export const Roles = (...roles: AuthenticatedIdentity["roles"]) => SetMetadata(REQUIRED_ROLES, roles);
export const RegieAccess = () => applyDecorators(UseGuards(RegieAuthGuard, RolesGuard), Roles("regie", "admin"));

export const CurrentIdentity = createParamDecorator((_data: unknown, context: ExecutionContext) => {
  const request = context.switchToHttp().getRequest<{ user?: AuthenticatedIdentity }>();
  return request.user;
});

@Injectable()
export class AuthGuard implements CanActivate {
  private readonly auth: AuthService;

  constructor(auth: AuthService) {
    this.auth = auth;
  }

  async canActivate(context: ExecutionContext): Promise<boolean> {
    const request = context.switchToHttp().getRequest<{
      headers: { authorization?: string };
      user?: AuthenticatedIdentity;
    }>();
    const token = bearerToken(request.headers.authorization);
    if (!token) throw new UnauthorizedException("Connexion requise.");
    request.user = await this.auth.verifyAccessToken(token);
    return true;
  }
}

@Injectable()
export class RolesGuard implements CanActivate {
  private readonly reflector: Reflector;

  constructor(reflector: Reflector) {
    this.reflector = reflector;
  }

  canActivate(context: ExecutionContext): boolean {
    const required = this.reflector.getAllAndOverride<AuthenticatedIdentity["roles"]>(REQUIRED_ROLES, [
      context.getHandler(),
      context.getClass(),
    ]);
    if (!required?.length) return true;
    const request = context.switchToHttp().getRequest<{ user?: AuthenticatedIdentity }>();
    if (!request.user || !required.some((role) => request.user!.roles.includes(role))) {
      throw new UnauthorizedException("Rôle insuffisant.");
    }
    return true;
  }
}

@Injectable()
export class RegieAuthGuard implements CanActivate {
  private readonly auth: AuthService;
  private readonly config: AppConfig;

  constructor(auth: AuthService, @Inject(CONFIG) config: AppConfig) {
    this.auth = auth;
    this.config = config;
  }

  async canActivate(context: ExecutionContext): Promise<boolean> {
    const request = context.switchToHttp().getRequest<{
      headers: { authorization?: string };
      user?: AuthenticatedIdentity;
    }>();
    const header = request.headers.authorization ?? "";
    const token = bearerToken(header);
    if (
      this.config.nodeEnv === "development" &&
      this.config.regieToken.length > 0 &&
      token !== null &&
      safeEqual(token, this.config.regieToken)
    ) {
      request.user = {
        userId: "development-regie",
        deviceId: "development-regie",
        accountCreatedAt: new Date(0),
        accountVerified: true,
        roles: ["regie"],
      };
      return true;
    }
    if (!token) throw new UnauthorizedException("Commande réservée à la régie.");
    const identity = await this.auth.verifyAccessToken(token);
    request.user = identity;
    return true;
  }
}

@Injectable()
export class AuthRateLimitGuard implements CanActivate {
  private readonly requests = new Map<string, number[]>();
  private readonly windowMs = 60_000;
  private readonly limit = 10;

  reset(): void {
    this.requests.clear();
  }

  canActivate(context: ExecutionContext): boolean {
    const request = context.switchToHttp().getRequest<{ ip?: string; socket?: { remoteAddress?: string } }>();
    const address = request.ip ?? request.socket?.remoteAddress;
    if (!address) throw new UnauthorizedException("Adresse réseau indisponible.");
    const now = Date.now();
    for (const [knownAddress, timestamps] of this.requests) {
      if (timestamps.every((timestamp) => now - timestamp >= this.windowMs)) this.requests.delete(knownAddress);
    }
    const recent = (this.requests.get(address) ?? []).filter((timestamp) => now - timestamp < this.windowMs);
    if (recent.length >= this.limit) {
      this.requests.set(address, recent);
      throw new HttpException("Trop de requêtes. Réessayez dans une minute.", HttpStatus.TOO_MANY_REQUESTS);
    }
    recent.push(now);
    this.requests.set(address, recent);
    return true;
  }
}

function bearerToken(header: string | undefined): string | null {
  if (!header?.startsWith("Bearer ")) return null;
  const token = header.slice(7).trim();
  return token.length > 0 ? token : null;
}

function safeEqual(a: string, b: string): boolean {
  const left = Buffer.from(a);
  const right = Buffer.from(b);
  return left.length === right.length && timingSafeEqual(left, right);
}
