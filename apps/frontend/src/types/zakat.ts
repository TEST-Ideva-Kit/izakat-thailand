export interface AssetBreakdownItem {
  assetId: string;
  type: string;
  valueUSD: string;
  isZakatable: boolean;
  meetsHawl: boolean;
}

export interface CalculationBreakdown {
  assets: AssetBreakdownItem[];
  totalAssets: string;
  totalLiabilities: string;
  zakatableWealth: string;
  nisabValueUSD: string;
  meetsNisab: boolean;
  provisional: true;
  policyId: string;
  zakatRate: number;
  zakatDue: string;
  currency: string;
}

export interface ZakatCalculation {
  id: string;
  userId: string;
  zakatDue: string;
  currency: string;
  nisabValueUsed: string;
  zakatableWealth: string;
  breakdown: CalculationBreakdown;
  calculationDate: string;
  status: 'pending' | 'paid';
  createdAt: string;
}

export type NisabPreference = 'gold' | 'silver';

export interface CalculateZakatRequest {
  nisabPreference: NisabPreference;
  currency: string;
  goldPricePerGram?: string;
  silverPricePerGram?: string;
}
