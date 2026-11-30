/** Horloge du serveur : la seule qui compte pour les votes et les manches. Remplaçable dans les tests. */
export interface Clock {
  now(): Date;
}

export const CLOCK = Symbol("CLOCK");

export const systemClock: Clock = { now: () => new Date() };
