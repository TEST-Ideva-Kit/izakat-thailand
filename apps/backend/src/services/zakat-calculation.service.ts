import { NisabService, NisabPreferenceType } from './nisab.service';
import { HawlService } from './hawl.service';
import { ShafiClassification, AssetType } from '../models/asset.entity';
import { CalculationBreakdown } from '../models/zakat-calculation.entity';
import { formatMoney, MAX_UNITS, multiplyRatio, parseMoney, roundMoney } from '../../../shared/money';

export const ZAKAT_RATE = 0.025;

export interface AssetInput {
  id: string;
  type: AssetType;
  valueUSD: string | number;
  shafiClassification: ShafiClassification;
  hawlDaysElapsed: number;
  isPersonalUse?: boolean;
}

export interface LiabilityInput {
  id: string;
  amountUSD: string | number;
}

export interface ZakatCalculationInput {
  assets: AssetInput[];
  liabilities: LiabilityInput[];
  nisabPreference: NisabPreferenceType;
  currency?: string;
}

export interface ZakatCalculationResult {
  breakdown: CalculationBreakdown;
  zakatDue: string;
  meetsNisab: boolean;
}

/**
 * Core Zakat calculation engine following Shafi'i jurisprudence.
 *
 * Rules applied:
 * 1. Only zakatable assets (per ShafiClassification) are included.
 * 2. Personal residences are excluded; investment property is included.
 * 3. Gold jewellery for personal use is included (Shafi'i position).
 * 4. Only assets with completed Hawl (354 lunar days) are included.
 * 5. Liability deductions need an approved policy and are rejected until then.
 * 6. If net zakatable wealth < Nisab, Zakat = 0.
 * 7. Zakat rate is 2.5% of net zakatable wealth.
 */
export class ZakatCalculationService {
  constructor(
    private readonly nisabService: NisabService,
    private readonly hawlService: HawlService,
  ) {}

  calculate(input: ZakatCalculationInput): ZakatCalculationResult {
    const currency = input.currency ?? 'USD';
    if (currency !== 'USD') throw new TypeError('Only USD synthetic calculations are supported');

    if (input.liabilities.length > 0) {
      throw new TypeError('Liability deductions require an approved policy');
    }

    // Step 1: Filter and classify assets
    const assetBreakdown = input.assets.map((asset) => {
      const isZakatable = this.isAssetZakatable(asset);
      const hawlStatus = this.hawlService.checkHawlByDays(asset.hawlDaysElapsed);
      const includedInCalc = isZakatable && hawlStatus.meetsHawl;

      return {
        assetId: asset.id,
        type: asset.type,
        valueUSD: parseMoney(asset.valueUSD),
        isZakatable,
        meetsHawl: hawlStatus.meetsHawl,
        includedValue: includedInCalc ? parseMoney(asset.valueUSD) : 0n,
      };
    });

    // Step 2: Sum zakatable asset values (only those meeting Hawl)
    const totalZakatableAssets = assetBreakdown.reduce((sum, a) => {
      const total = sum + a.includedValue;
      if (total > MAX_UNITS) throw new RangeError('Calculation total exceeds decimal(20,8)');
      return total;
    }, 0n);

    const totalLiabilities = 0n;
    const zakatableWealth = totalZakatableAssets;

    // Step 5: Check Nisab
    const nisabValueUSD = this.nisabService.getNisabThresholdUSD(input.nisabPreference);
    const meetsNisab = this.nisabService.meetsNisab(formatMoney(zakatableWealth), input.nisabPreference);

    // Step 6: Calculate Zakat
    const zakatDue = meetsNisab
      ? formatMoney(roundMoney(multiplyRatio(zakatableWealth, 25, 1000)))
      : '0';

    const breakdown: CalculationBreakdown = {
      assets: assetBreakdown.map(({ assetId, type, valueUSD, isZakatable, meetsHawl }) => ({
        assetId,
        type,
        valueUSD: formatMoney(valueUSD),
        isZakatable,
        meetsHawl,
      })),
      totalAssets: formatMoney(totalZakatableAssets),
      totalLiabilities: formatMoney(totalLiabilities),
      zakatableWealth: formatMoney(zakatableWealth),
      nisabValueUSD,
      meetsNisab,
      zakatRate: ZAKAT_RATE,
      zakatDue,
      currency,
      provisional: true,
      policyId: 'provisional-2026.1',
    };

    return { breakdown, zakatDue, meetsNisab };
  }

  private isAssetZakatable(asset: AssetInput): boolean {
    if (asset.shafiClassification === ShafiClassification.EXEMPT) return false;
    if (asset.shafiClassification === ShafiClassification.PERSONAL_RESIDENCE) return false;
    // Investment property is zakatable
    if (asset.shafiClassification === ShafiClassification.INVESTMENT_PROPERTY) return true;
    // In Shafi'i madhab, gold jewellery for personal use is still zakatable
    // (unlike the Hanafi position which exempts it)
    return true;
  }

}
