import { parseMoney, formatAmount } from '../../../../shared/money';
import { useTranslation } from 'next-i18next';
import type { ZakatCalculation } from '../../types/zakat';

interface CalculationBreakdownProps {
  calculation: ZakatCalculation;
}

const pct = (value: number) => `${(value * 100).toFixed(1)}%`;

export function CalculationBreakdown({ calculation }: CalculationBreakdownProps) {
  const { t } = useTranslation('common');
  const { breakdown } = calculation;
  const fmt = (v: string) => `${breakdown.currency} ${formatAmount(parseMoney(v))}`;

  return (
    <section aria-label={t('zakat.breakdown')}>
      <h2>{t('zakat.breakdown')}</h2>
      <p role="note">Provisional and unapproved — synthetic policy {breakdown.policyId}. Based on the assets and amounts you selected.</p>

      <dl>
        <div>
          <dt>{t('zakat.totalAssets')}</dt>
          <dd>{fmt(breakdown.totalAssets)}</dd>
        </div>
        <div>
          <dt>{t('zakat.totalLiabilities')}</dt>
          <dd>−{fmt(breakdown.totalLiabilities)}</dd>
        </div>
        <div>
          <dt>{t('zakat.zakatableWealth')}</dt>
          <dd>{fmt(breakdown.zakatableWealth)}</dd>
        </div>
        <div>
          <dt>{t('zakat.nisab')}</dt>
          <dd>{fmt(breakdown.nisabValueUSD)}</dd>
        </div>
        <div>
          <dt>Meets Nisab</dt>
          <dd aria-label={breakdown.meetsNisab ? 'Yes' : 'No'}>
            {breakdown.meetsNisab ? '✓ Yes' : '✗ No'}
          </dd>
        </div>
        <div>
          <dt>{t('zakat.rate')}</dt>
          <dd>{pct(breakdown.zakatRate)}</dd>
        </div>
        <div>
          <dt>{t('zakat.amount')}</dt>
          <dd>
            <strong>{fmt(breakdown.zakatDue)}</strong>
          </dd>
        </div>
      </dl>

      {breakdown.assets.length > 0 && (
        <details>
          <summary>Asset breakdown ({breakdown.assets.length} items)</summary>
          <table>
            <caption>Individual asset details</caption>
            <thead>
              <tr>
                <th scope="col">Type</th>
                <th scope="col">Value</th>
                <th scope="col">Zakatable</th>
                <th scope="col">Hawl Met</th>
              </tr>
            </thead>
            <tbody>
              {breakdown.assets.map((asset) => (
                <tr key={asset.assetId}>
                  <td>{asset.type}</td>
                  <td>{fmt(asset.valueUSD)}</td>
                  <td>{asset.isZakatable ? '✓' : '✗'}</td>
                  <td>{asset.meetsHawl ? '✓' : '✗'}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </details>
      )}

      {!breakdown.meetsNisab && (
        <p role="status">
          Your zakatable wealth ({fmt(breakdown.zakatableWealth)}) does not meet the
          Nisab threshold ({fmt(breakdown.nisabValueUSD)}). This provisional fixture is below its supplied threshold; it does not establish an obligation.
        </p>
      )}
    </section>
  );
}
