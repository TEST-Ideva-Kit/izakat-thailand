import { ZakatCalculationService, ZAKAT_RATE } from '../../src/services/zakat-calculation.service';
import { NisabService } from '../../src/services/nisab.service';
import { HawlService } from '../../src/services/hawl.service';
import { AssetType, ShafiClassification } from '../../src/models/asset.entity';

describe('ZakatCalculationService', () => {
  const nisab = new NisabService(60, 0.80); // $60/g gold, $0.80/g silver
  const hawl = new HawlService();
  const service = new ZakatCalculationService(nisab, hawl);

  const NISAB_USD = 5100; // 85g × $60

  describe('ZAKAT_RATE constant', () => {
    it('is 2.5% (0.025)', () => {
      expect(ZAKAT_RATE).toBe(0.025);
    });
  });

  describe('TC-001: Cash only — meets Nisab, Hawl complete', () => {
    it('returns $250 Zakat on $10,000 cash with Hawl met', () => {
      const result = service.calculate({
        assets: [{ id: 'a1', type: AssetType.CASH, valueUSD: 10000, shafiClassification: ShafiClassification.ZAKATABLE, hawlDaysElapsed: 354 }],
        liabilities: [],
        nisabPreference: 'gold',
      });
      expect(result.zakatDue).toBe('250');
      expect(result.meetsNisab).toBe(true);
      expect(result.breakdown.zakatableWealth).toBe('10000');
    });
  });

  describe('TC-002: Cash only — below Nisab', () => {
    it('returns $0 Zakat when wealth is below Nisab', () => {
      const result = service.calculate({
        assets: [{ id: 'a1', type: AssetType.CASH, valueUSD: 3000, shafiClassification: ShafiClassification.ZAKATABLE, hawlDaysElapsed: 354 }],
        liabilities: [],
        nisabPreference: 'gold',
      });
      expect(result.zakatDue).toBe('0');
      expect(result.meetsNisab).toBe(false);
    });
  });

  describe('TC-003: Hawl not yet complete', () => {
    it('returns $0 Zakat when Hawl is not met even if wealth exceeds Nisab', () => {
      const result = service.calculate({
        assets: [{ id: 'a1', type: AssetType.CASH, valueUSD: 10000, shafiClassification: ShafiClassification.ZAKATABLE, hawlDaysElapsed: 200 }],
        liabilities: [],
        nisabPreference: 'gold',
      });
      expect(result.zakatDue).toBe('0');
      expect(result.breakdown.assets[0].meetsHawl).toBe(false);
    });
  });

  describe('liabilities', () => {
    it('requires approved policy rather than silently deducting liabilities', () => {
      expect(() => service.calculate({
        assets: [{ id: 'a1', type: AssetType.CASH, valueUSD: 15000, shafiClassification: ShafiClassification.ZAKATABLE, hawlDaysElapsed: 354 }],
        liabilities: [{ id: 'l1', amountUSD: 3000 }],
        nisabPreference: 'gold',
      })).toThrow('Liability deductions require an approved policy');
    });
  });

  describe('TC-017: Gold jewellery — Shafi\'i position (still zakatable)', () => {
    it('includes personal-use gold in zakatable wealth (Shafi\'i madhab)', () => {
      const result = service.calculate({
        assets: [{ id: 'a1', type: AssetType.GOLD, valueUSD: 6000, shafiClassification: ShafiClassification.ZAKATABLE, hawlDaysElapsed: 354, isPersonalUse: true }],
        liabilities: [],
        nisabPreference: 'gold',
      });
      expect(result.breakdown.assets[0].isZakatable).toBe(true);
      expect(result.zakatDue).toBe('150');
    });
  });

  describe('TC-019: Personal residence — exempt', () => {
    it('excludes personal residence from zakatable wealth', () => {
      const result = service.calculate({
        assets: [{ id: 'a1', type: AssetType.PROPERTY, valueUSD: 200000, shafiClassification: ShafiClassification.PERSONAL_RESIDENCE, hawlDaysElapsed: 354 }],
        liabilities: [],
        nisabPreference: 'gold',
      });
      expect(result.breakdown.assets[0].isZakatable).toBe(false);
      expect(result.zakatDue).toBe('0');
      expect(result.breakdown.zakatableWealth).toBe('0');
    });
  });

  describe('TC-020: Exactly at Nisab threshold', () => {
    it('calculates Zakat when wealth exactly equals Nisab', () => {
      const result = service.calculate({
        assets: [{ id: 'a1', type: AssetType.CASH, valueUSD: NISAB_USD, shafiClassification: ShafiClassification.ZAKATABLE, hawlDaysElapsed: 354 }],
        liabilities: [],
        nisabPreference: 'gold',
      });
      expect(result.meetsNisab).toBe(true);
      expect(result.zakatDue).toBe('127.5');
    });
  });

  describe('TC-009: Mixed assets — cash + gold', () => {
    it('sums eligible assets and computes correct Zakat', () => {
      const result = service.calculate({
        assets: [
          { id: 'a1', type: AssetType.CASH, valueUSD: 4000, shafiClassification: ShafiClassification.ZAKATABLE, hawlDaysElapsed: 354 },
          { id: 'a2', type: AssetType.GOLD, valueUSD: 3000, shafiClassification: ShafiClassification.ZAKATABLE, hawlDaysElapsed: 354 },
        ],
        liabilities: [],
        nisabPreference: 'gold',
      });
      expect(result.breakdown.zakatableWealth).toBe('7000');
      expect(result.zakatDue).toBe('175');
    });
  });

  describe('empty assets', () => {
    it('returns $0 Zakat with no assets', () => {
      const result = service.calculate({ assets: [], liabilities: [], nisabPreference: 'gold' });
      expect(result.zakatDue).toBe('0');
      expect(result.meetsNisab).toBe(false);
    });
  });

  describe('breakdown structure', () => {
    it('includes nisabValueUSD, zakatRate, and currency in breakdown', () => {
      const result = service.calculate({
        assets: [{ id: 'a1', type: AssetType.CASH, valueUSD: 10000, shafiClassification: ShafiClassification.ZAKATABLE, hawlDaysElapsed: 354 }],
        liabilities: [],
        nisabPreference: 'gold',
        currency: 'USD',
      });
      expect(result.breakdown.nisabValueUSD).toBe(String(NISAB_USD));
      expect(result.breakdown.zakatRate).toBe(0.025);
      expect(result.breakdown.currency).toBe('USD');
      expect(result.breakdown.provisional).toBe(true);
    });
  });

  it('rejects non-USD synthetic calculations and aggregate overflow', () => {
    const asset = { id: 'a1', type: AssetType.CASH, valueUSD: '999999999999.99999999', shafiClassification: ShafiClassification.ZAKATABLE, hawlDaysElapsed: 354 };
    expect(() => service.calculate({ assets: [asset], liabilities: [], nisabPreference: 'gold', currency: 'THB' })).toThrow('Only USD synthetic calculations are supported');
    expect(() => service.calculate({ assets: [asset, { ...asset, id: 'a2' }], liabilities: [], nisabPreference: 'gold' })).toThrow('Calculation total exceeds decimal(20,8)');
  });
});
