import { parseEvent, type EphemeralEvent, type OfficialEvent } from "@arene/contracts";

type Envelope = "type" | "battleId" | "seq" | "at";
export type OfficialFields<T extends OfficialEvent["type"]> = Omit<Extract<OfficialEvent, { type: T }>, Envelope>;
export type EphemeralFields<T extends EphemeralEvent["type"]> = Omit<Extract<EphemeralEvent, { type: T }>, Envelope>;

/**
 * Journal des événements d'une bataille. Chaque événement officiel reçoit le numéro suivant (seq, à
 * partir de 1) et l'heure du serveur, puis passe le vérificateur du contrat : le moteur ne peut pas
 * émettre un événement hors schéma. Un client qui a raté des numéros demande eventsAfter(son dernier seq).
 */
export class EventLog {
  private readonly events: OfficialEvent[] = [];
  private readonly battleId: string;
  private readonly now: () => Date;

  constructor(battleId: string, now: () => Date) {
    this.battleId = battleId;
    this.now = now;
  }

  get lastSeq(): number {
    return this.events.length;
  }

  official<T extends OfficialEvent["type"]>(type: T, fields: OfficialFields<T>): Extract<OfficialEvent, { type: T }> {
    const event = { type, battleId: this.battleId, seq: this.events.length + 1, at: this.now().toISOString(), ...fields };
    parseEvent(event);
    this.events.push(event as unknown as OfficialEvent);
    return event as unknown as Extract<OfficialEvent, { type: T }>;
  }

  /** Événement éphémère : sans numéro, jamais enregistré. */
  ephemeral<T extends EphemeralEvent["type"]>(type: T, fields: EphemeralFields<T>): Extract<EphemeralEvent, { type: T }> {
    const event = { type, battleId: this.battleId, at: this.now().toISOString(), ...fields };
    parseEvent(event);
    return event as unknown as Extract<EphemeralEvent, { type: T }>;
  }

  /** Événements officiels de numéro strictement supérieur à seq, pour la resynchronisation. */
  after(seq: number): readonly OfficialEvent[] {
    return this.events.slice(Math.max(0, seq));
  }
}
