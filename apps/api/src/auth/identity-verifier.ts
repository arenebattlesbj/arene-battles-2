import { Inject, Injectable, UnauthorizedException } from "@nestjs/common";
import { createRemoteJWKSet, jwtVerify } from "jose";
import { CONFIG, type AppConfig } from "../config.ts";
import type { IdentityProvider } from "./auth.repository.ts";

export const IDENTITY_VERIFIER = Symbol("IDENTITY_VERIFIER");

export interface VerifiedIdentity {
  provider: IdentityProvider;
  providerId: string;
  email: string;
  emailVerified: boolean;
  displayName: string;
}

export interface IdentityVerifier {
  verifyGoogle(identityToken: string): Promise<VerifiedIdentity>;
  verifyFacebook(accessToken: string): Promise<VerifiedIdentity>;
}

@Injectable()
export class SocialIdentityVerifier implements IdentityVerifier {
  private readonly config: AppConfig;

  constructor(@Inject(CONFIG) config: AppConfig) {
    this.config = config;
  }

  async verifyGoogle(identityToken: string): Promise<VerifiedIdentity> {
    if (this.config.googleClientIds.length === 0) {
      throw new UnauthorizedException("La connexion Google n'est pas configurée.");
    }
    try {
      const jwks = createRemoteJWKSet(new URL("https://www.googleapis.com/oauth2/v3/certs"));
      const { payload } = await jwtVerify(identityToken, jwks, {
        issuer: ["https://accounts.google.com", "accounts.google.com"],
        audience: this.config.googleClientIds,
      });
      if (
        typeof payload.sub !== "string" ||
        typeof payload.email !== "string" ||
        payload.email_verified !== true ||
        typeof payload.name !== "string"
      ) {
        throw new UnauthorizedException("Le compte Google ne fournit pas une identité vérifiée.");
      }
      return {
        provider: "google",
        providerId: payload.sub,
        email: payload.email,
        emailVerified: true,
        displayName: payload.name,
      };
    } catch (error) {
      if (error instanceof UnauthorizedException) throw error;
      throw new UnauthorizedException("Le jeton Google est invalide ou expiré.");
    }
  }

  async verifyFacebook(accessToken: string): Promise<VerifiedIdentity> {
    if (!this.config.facebookAppId || !this.config.facebookAppSecret) {
      throw new UnauthorizedException("La connexion Facebook n'est pas configurée.");
    }
    try {
      const debugUrl = new URL("https://graph.facebook.com/debug_token");
      debugUrl.search = new URLSearchParams({
        input_token: accessToken,
        access_token: `${this.config.facebookAppId}|${this.config.facebookAppSecret}`,
      }).toString();
      const debugResponse = await fetch(debugUrl);
      if (!debugResponse.ok) throw new UnauthorizedException("Le jeton Facebook est invalide.");
      const debugResult = (await debugResponse.json()) as {
        data?: { is_valid?: boolean; app_id?: string; user_id?: string };
      };
      const details = debugResult.data;
      if (!details?.is_valid || details.app_id !== this.config.facebookAppId || !details.user_id) {
        throw new UnauthorizedException("Le jeton Facebook est invalide ou expiré.");
      }

      const profileUrl = new URL("https://graph.facebook.com/me");
      profileUrl.search = new URLSearchParams({ fields: "id,name,email", access_token: accessToken }).toString();
      const profileResponse = await fetch(profileUrl);
      if (!profileResponse.ok) throw new UnauthorizedException("Le profil Facebook est indisponible.");
      const profile = (await profileResponse.json()) as { id?: string; name?: string; email?: string };
      if (
        profile.id !== details.user_id ||
        typeof profile.email !== "string" ||
        typeof profile.name !== "string"
      ) {
        throw new UnauthorizedException("Le profil Facebook doit fournir un e-mail.");
      }
      return {
        provider: "facebook",
        providerId: profile.id,
        email: profile.email,
        emailVerified: true,
        displayName: profile.name,
      };
    } catch (error) {
      if (error instanceof UnauthorizedException) throw error;
      throw new UnauthorizedException("Impossible de vérifier le jeton Facebook.");
    }
  }
}
