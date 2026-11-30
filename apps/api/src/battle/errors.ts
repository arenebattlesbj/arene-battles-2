/**
 * Commande refusée par le règlement (mauvais moment, mauvaise valeur). Le code sert aux clients et
 * aux tests ; le message, en français, sert aux journaux et à la régie.
 */
export class RuleViolation extends Error {
  override name = "RuleViolation";
  readonly code: string;

  constructor(code: string, message: string) {
    super(message);
    this.code = code;
  }
}
