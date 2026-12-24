import { env } from '../config/env';
import { FACTOR, formatMoney, parseMoney } from '../../../shared/money';

export interface NisabValues {
  goldGrams: number;
  silverGrams: number;
  goldPricePerGram: string | null;
  silverPricePerGram: string | null;
  goldNisabUSD: string | null;
  silverNisabUSD: string | null;
}

export type NisabPreferenceType = 'gold' | 'silver';

/**
 * Provides Nisab threshold calculations per Shafi'i jurisprudence.
 *
 * Nisab for gold: 20 mithqal = ~85 grams
 * Nisab for silver: 200 dirhams = ~595 grams
 *
 * This synthetic prototype accepts only the supplied fixture price for the
 * selected standard; it is not an approved calculation policy.
 */
export class NisabService {
  private readonly goldPricePerGram?: string | number;
  private readonly silverPricePerGram?: string | number;
  private readonly goldNisabGrams: number;
  private readonly silverNisabGrams: number;

  constructor(
    goldPricePerGram?: string | number,
    silverPricePerGram?: string | number,
  ) {
    this.goldNisabGrams = env.nisab.goldGrams;
    this.silverNisabGrams = env.nisab.silverGrams;
    this.goldPricePerGram = goldPricePerGram;
    this.silverPricePerGram = silverPricePerGram;
  }

  getNisabValues(): NisabValues {
    return {
      goldGrams: this.goldNisabGrams,
      silverGrams: this.silverNisabGrams,
      goldPricePerGram: this.formatOptionalPrice(this.goldPricePerGram),
      silverPricePerGram: this.formatOptionalPrice(this.silverPricePerGram),
      goldNisabUSD: this.formatOptionalThreshold('gold'),
      silverNisabUSD: this.formatOptionalThreshold('silver'),
    };
  }

  getNisabThresholdUSD(preference: NisabPreferenceType): string {
    this.validatePreference(preference);
    const price = this.requireSelectedPrice(preference);
    const grams = preference === 'gold' ? this.goldNisabGrams : this.silverNisabGrams;
    return formatMoney(price * BigInt(grams));
  }

  meetsNisab(zakatableWealthUSD: string | number, preference: NisabPreferenceType): boolean {
    return parseMoney(zakatableWealthUSD) >= parseMoney(this.getNisabThresholdUSD(preference));
  }

  getGoldValueUSD(grams: number): string {
    return this.multiplyGrams(this.requireSelectedPrice('gold'), grams);
  }

  getSilverValueUSD(grams: number): string {
    return this.multiplyGrams(this.requireSelectedPrice('silver'), grams);
  }

  private requireSelectedPrice(preference: NisabPreferenceType): bigint {
    const raw = preference === 'gold' ? this.goldPricePerGram : this.silverPricePerGram;
    if (raw == null) throw new TypeError(`${preference} price per gram is required`);
    const price = parseMoney(raw);
    if (price === 0n) throw new RangeError(`${preference} price per gram must be greater than zero`);
    return price;
  }

  private formatOptionalPrice(raw: string | number | undefined): string | null {
    if (raw == null) return null;
    try {
      const price = parseMoney(raw);
      return price === 0n ? null : formatMoney(price);
    } catch {
      return null;
    }
  }

  private formatOptionalThreshold(preference: NisabPreferenceType): string | null {
    try {
      return this.getNisabThresholdUSD(preference);
    } catch {
      return null;
    }
  }

  private multiplyGrams(price: bigint, grams: number): string {
    const gramUnits = parseMoney(grams);
    return formatMoney((price * gramUnits) / FACTOR);
  }

  private validatePreference(preference: NisabPreferenceType): void {
    if (preference !== 'gold' && preference !== 'silver') {
      throw new TypeError('Nisab preference must be gold or silver');
    }
  }
}
