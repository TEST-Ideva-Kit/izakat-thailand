/**
 * CurrencyConversionService provides USD exchange rates for multi-currency
 * asset and liability aggregation.
 *
 * In production, replace the static fallback with a live FX rate API
 * (e.g., exchangerate-api.com, openexchangerates.org). Cache rates in Redis
 * with a TTL of ~1 hour.
 */

export interface ExchangeRates {
  base: string;
  rates: Record<string, number>;
  fetchedAt: Date;
}

// Static fallback rates (USD base). Update periodically for accuracy.
const STATIC_RATES_USD: Record<string, number> = {
  USD: 1,
  THB: 36.5,
  MYR: 4.7,
  SGD: 1.35,
  EUR: 0.92,
  GBP: 0.79,
  AED: 3.67,
  SAR: 3.75,
};

export class CurrencyService {
  private cachedRates: ExchangeRates | null = null;

  async getRates(): Promise<ExchangeRates> {
    if (this.cachedRates) return this.cachedRates;
    // TODO: Replace with live FX API call + Redis caching
    this.cachedRates = {
      base: 'USD',
      rates: STATIC_RATES_USD,
      fetchedAt: new Date(),
    };
    return this.cachedRates;
  }

  async convertToUSD(amount: number, fromCurrency: string): Promise<number> {
    const { rates } = await this.getRates();
    const rate = rates[fromCurrency];
    if (!rate) throw new Error(`Unsupported currency: ${fromCurrency}`);
    return amount / rate;
  }

  async convertFromUSD(amountUSD: number, toCurrency: string): Promise<number> {
    const { rates } = await this.getRates();
    const rate = rates[toCurrency];
    if (!rate) throw new Error(`Unsupported currency: ${toCurrency}`);
    return amountUSD * rate;
  }

  getSupportedCurrencies(): string[] {
    return Object.keys(STATIC_RATES_USD);
  }
}

export const currencyService = new CurrencyService();
