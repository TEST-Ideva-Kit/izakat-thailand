import { NisabService } from '../../src/services/nisab.service';

describe('NisabService', () => {
  // Gold $60/g, Silver $0.80/g — stable fixture prices matching shafii-zakat-cases.json
  const service = new NisabService(60, 0.80);

  describe('getNisabValues', () => {
    it('returns correct gold Nisab in USD (85g × $60 = $5,100)', () => {
      const values = service.getNisabValues();
      expect(values.goldNisabUSD).toBe('5100');
    });

    it('returns correct silver Nisab in USD (595g × $0.80 = $476)', () => {
      const values = service.getNisabValues();
      expect(values.silverNisabUSD).toBe('476');
    });

    it('exposes gold Nisab gram threshold (85g)', () => {
      expect(service.getNisabValues().goldGrams).toBe(85);
    });

    it('exposes silver Nisab gram threshold (595g)', () => {
      expect(service.getNisabValues().silverGrams).toBe(595);
    });
  });

  describe('getNisabThresholdUSD', () => {
    it('returns gold threshold for gold preference', () => {
      expect(service.getNisabThresholdUSD('gold')).toBe('5100');
    });

    it('returns silver threshold for silver preference', () => {
      expect(service.getNisabThresholdUSD('silver')).toBe('476');
    });
  });

  describe('meetsNisab', () => {
    it('returns true when wealth exactly equals Nisab (gold)', () => {
      expect(service.meetsNisab(5100, 'gold')).toBe(true);
    });

    it('returns true when wealth exceeds Nisab (gold)', () => {
      expect(service.meetsNisab(10000, 'gold')).toBe(true);
    });

    it('returns false when wealth is below Nisab (gold)', () => {
      expect(service.meetsNisab(3000, 'gold')).toBe(false);
    });

    it('returns true when wealth meets silver Nisab but not gold', () => {
      // $500 > silver Nisab ($476) but < gold Nisab ($5,100)
      expect(service.meetsNisab(500, 'silver')).toBe(true);
      expect(service.meetsNisab(500, 'gold')).toBe(false);
    });
  });

  describe('getGoldValueUSD', () => {
    it('calculates gold value correctly (90g × $60 = $5,400)', () => {
      expect(service.getGoldValueUSD(90)).toBe('5400');
    });

    it('returns 0 for 0 grams', () => {
      expect(service.getGoldValueUSD(0)).toBe('0');
    });
  });

  describe('getSilverValueUSD', () => {
    it('calculates silver value correctly (600g × $0.80 = $480)', () => {
      expect(service.getSilverValueUSD(600)).toBe('480');
    });

  it('allows the inactive price to be absent and validates the selected price', () => {
    const goldOnly = new NisabService(60);
    expect(goldOnly.getNisabThresholdUSD('gold')).toBe('5100');
    expect(() => goldOnly.getNisabThresholdUSD('silver')).toThrow('silver price per gram is required');
  });

  it.each([0, -1, Number.NaN, '1.000000001'])('validates an unusable selected price: %s', (price) => {
    const serviceWithBadGold = new NisabService(price, 0.8);
    expect(() => serviceWithBadGold.getNisabThresholdUSD('gold')).toThrow();
  });

  it('does not validate an inactive supplied price', () => {
    const goldOnly = new NisabService(60, 'invalid');
    expect(goldOnly.getNisabThresholdUSD('gold')).toBe('5100');
  });

  it('supports fractional grams exactly', () => {
    const goldOnly = new NisabService('60');
    expect(goldOnly.getGoldValueUSD(0.5)).toBe('30');
  });
  });
});
