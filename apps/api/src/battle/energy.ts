import { RuleViolation } from "./errors.ts";
import { ENERGY_TIERS, SCALE } from "./rules.ts";

/**
 * Énergie d'une tribune, sur 10 000. Elle monte avec le tambour, les cadeaux gratuits et les cadeaux
 * payants, et ne touche jamais le score. Le palier 100 % ne s'ouvre que si assez de supporters
 * différents ont participé : l'argent fait monter, la foule ouvre la transformation finale (D-012).
 */
export class EnergyGauge {
  private level = 0;
  private produced = 0;
  private readonly contributors = new Set<string>();
  private readonly reached = new Set<number>();
  private readonly finalTierMinSupporters: number;

  constructor(finalTierMinSupporters: number) {
    this.finalTierMinSupporters = finalTierMinSupporters;
  }

  /** Niveau de la jauge, sur 10 000. */
  get value(): number {
    return this.level;
  }

  /** Énergie produite sur toute la bataille, sans plafond : elle désigne la Coupe des supporters. */
  get total(): number {
    return this.produced;
  }

  get supporters(): number {
    return this.contributors.size;
  }

  /** Ajoute de l'énergie ; renvoie les paliers franchis à cette occasion (sur 10 000). */
  add(contributorId: string, amount: number): number[] {
    if (!Number.isSafeInteger(amount) || amount <= 0) {
      throw new RuleViolation("ENERGY_AMOUNT", `L'énergie ajoutée doit être un entier positif, reçu ${amount}.`);
    }
    this.contributors.add(contributorId);
    this.produced += amount;
    const ceiling = this.contributors.size >= this.finalTierMinSupporters ? SCALE : SCALE - 1;
    this.level = Math.min(ceiling, this.level + amount);
    const crossed = ENERGY_TIERS.filter((tier) => this.level >= tier && !this.reached.has(tier));
    for (const tier of crossed) this.reached.add(tier);
    return crossed;
  }
}
