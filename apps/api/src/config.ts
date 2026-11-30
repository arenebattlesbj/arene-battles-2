/** Réglages du serveur, lus dans l'environnement (fichier .env à la racine, jamais commité). */
export interface AppConfig {
  port: number;
  databaseUrl: string;
  /** Schéma PostgreSQL à utiliser (les tests en créent un par passage). */
  databaseSchema: string;
  /** Jeton partagé de secours, autorisé uniquement en développement. */
  regieToken: string;
  /**
   * Identité déclarée autorisée uniquement dans les tests, jamais en production.
   */
  devIdentity: boolean;
  /** Intervalle du minuteur (fermeture des votes, ticks d'énergie), en ms. 0 : désactivé (tests). */
  tickMs: number;
  nodeEnv: string;
  jwtSecret: string;
  googleClientIds: string[];
  facebookAppId: string;
  facebookAppSecret: string;
  paymentMode: "sandbox" | "live";
  fedapaySecretKey: string;
  fedapayWebhookSecret: string;
  kkiapayPrivateKey: string;
  kkiapaySecret: string;
  kkiapayWebhookSecret: string;
}

export const CONFIG = Symbol("CONFIG");

export function loadConfig(env: NodeJS.ProcessEnv = process.env): AppConfig {
  const nodeEnv = env.NODE_ENV ?? "";
  const paymentMode = env.PAYMENT_MODE === "live" ? "live" : "sandbox";
  return {
    port: Number(env.API_PORT ?? 3000),
    databaseUrl: env.DATABASE_URL ?? "postgres://arene:arene@localhost:5435/arene",
    databaseSchema: env.DATABASE_SCHEMA ?? "public",
    regieToken: env.REGIE_TOKEN ?? "",
    devIdentity: nodeEnv === "test" && env.ARENE_DEV_IDENTITY === "1",
    tickMs: Number(env.TICK_MS ?? 250),
    nodeEnv,
    jwtSecret: env.JWT_SECRET ?? "",
    googleClientIds: (env.GOOGLE_CLIENT_IDS ?? "").split(",").map((id) => id.trim()).filter(Boolean),
    facebookAppId: env.FACEBOOK_APP_ID ?? "",
    facebookAppSecret: env.FACEBOOK_APP_SECRET ?? "",
    paymentMode,
    fedapaySecretKey: env.FEDAPAY_SECRET_KEY ?? "",
    fedapayWebhookSecret: env.FEDAPAY_WEBHOOK_SECRET ?? "",
    kkiapayPrivateKey: env.KKIAPAY_PRIVATE_KEY ?? "",
    kkiapaySecret: env.KKIAPAY_SECRET ?? "",
    kkiapayWebhookSecret: env.KKIAPAY_WEBHOOK_SECRET ?? "",
  };
}
