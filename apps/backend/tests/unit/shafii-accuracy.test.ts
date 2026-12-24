/**
 * Synthetic fixture checks for the legacy prototype. These examples verify
 * arithmetic only; they do not certify a Shafi'i rule or a production result.
 */
import { ZakatCalculationService } from '../../src/services/zakat-calculation.service';
import { NisabService } from '../../src/services/nisab.service';
import { HawlService } from '../../src/services/hawl.service';
import { AssetType, ShafiClassification } from '../../src/models/asset.entity';
import cases from '../fixtures/shafii-zakat-cases.json';

const service = new ZakatCalculationService(new NisabService(60, 0.80), new HawlService());

function mapAssetType(type: string): AssetType {
  const map: Record<string, AssetType> = {
    cash: AssetType.CASH,
    gold: AssetType.GOLD,
    silver: AssetType.SILVER,
    stocks: AssetType.STOCKS,
    business: AssetType.BUSINESS,
    property: AssetType.PROPERTY,
  };
  return map[type] ?? AssetType.CASH;
}

function mapAsset(asset: Record<string, unknown>, index: number) {
  const value = typeof asset.value === 'number' ? asset.value : 0;
  const price = typeof asset.pricePerGram === 'number' ? asset.pricePerGram : 1;
  return {
    id: `asset-${index}`,
    type: mapAssetType(asset.type as string),
    valueUSD: asset.unit === 'grams' ? value * price : value,
    shafiClassification: asset.isPersonalResidence
      ? ShafiClassification.PERSONAL_RESIDENCE
      : asset.heldForInvestment
        ? ShafiClassification.INVESTMENT_PROPERTY
        : ShafiClassification.ZAKATABLE,
    hawlDaysElapsed: typeof asset.hawlDaysElapsed === 'number' ? asset.hawlDaysElapsed : 0,
    isPersonalUse: asset.isPersonalUse === true,
  };
}

describe('synthetic legacy calculation fixtures', () => {
  cases.cases.forEach((testCase) => {
    const sourceAssets = testCase.assets as Record<string, unknown>[];
    const sourceLiabilities = testCase.liabilities as Record<string, unknown>[];
    const nonUsdCurrency = sourceAssets.find((asset) => asset.currency !== 'USD')?.currency;

    it(`${testCase.id}: ${testCase.description}`, () => {
      const input = {
        assets: sourceAssets.map(mapAsset),
        liabilities: sourceLiabilities.map((liability, index) => ({
          id: `liability-${index}`,
          amountUSD: liability.amount as number,
        })),
        nisabPreference: testCase.category === 'silver' ? 'silver' as const : 'gold' as const,
        currency: typeof nonUsdCurrency === 'string' ? nonUsdCurrency : 'USD',
      };

      if (sourceLiabilities.length > 0) {
        expect(() => service.calculate(input)).toThrow('Liability deductions require an approved policy');
        return;
      }

      if (nonUsdCurrency) {
        expect(() => service.calculate(input)).toThrow('Only USD synthetic calculations are supported');
        return;
      }

      const result = service.calculate(input);
      expect(result.zakatDue).toBe(String(testCase.expectedZakatDue ?? 0));
      expect(result.breakdown.provisional).toBe(true);
      expect(result.breakdown.policyId).toBe('provisional-2026.1');
    });
  });
});
