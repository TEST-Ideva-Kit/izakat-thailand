import { parseMoney, formatAmount } from '../../../../shared/money';
import { useTranslation } from 'next-i18next';

interface Asset {
  id: string;
  type: string;
  value: string;
  currency: string;
  acquisitionDate: string;
  shafiClassification: string;
}

interface Liability {
  id: string;
  type: string;
  amount: string;
  currency: string;
  dueDate?: string;
}

interface FinancialOverviewProps {
  assets: Asset[];
  liabilities: Liability[];
  onEditAsset?: (id: string) => void;
  onDeleteAsset?: (id: string) => void;
  onEditLiability?: (id: string) => void;
  onDeleteLiability?: (id: string) => void;
}

export function FinancialOverview({
  assets,
  liabilities,
  onEditAsset,
  onDeleteAsset,
  onEditLiability,
  onDeleteLiability,
}: FinancialOverviewProps) {
  const { t } = useTranslation('common');

  const totals = new Map<string, { assets: bigint; liabilities: bigint }>();
  let totalsUnavailable = false;
  try {
    for (const asset of assets) {
      const total = totals.get(asset.currency) ?? { assets: BigInt(0), liabilities: BigInt(0) };
      total.assets += parseMoney(asset.value);
      totals.set(asset.currency, total);
    }
    for (const liability of liabilities) {
      const total = totals.get(liability.currency) ?? { assets: BigInt(0), liabilities: BigInt(0) };
      total.liabilities += parseMoney(liability.amount);
      totals.set(liability.currency, total);
    }
  } catch {
    totalsUnavailable = true;
  }

  return (
    <section aria-label="Financial Overview">
      <h2>Financial Overview</h2>

      {totalsUnavailable ? (
        <p role="alert">Totals unavailable: invalid stored amount. Review the records below.</p>
      ) : Array.from(totals, ([currency, total]) => (
        <div key={currency} role="group" aria-label={`${currency} summary`}>
          <h3>{currency}</h3>
          <dl>
            <dt>{t('zakat.totalAssets')}</dt>
            <dd>{currency} {formatAmount(total.assets)}</dd>
            <dt>{t('zakat.totalLiabilities')}</dt>
            <dd>{currency} {formatAmount(total.liabilities)}</dd>
            <dt>Net Wealth</dt>
            <dd>{currency} {formatAmount(total.assets - total.liabilities)}</dd>
          </dl>
        </div>
      ))}

      <section aria-label={t('assets.title')}>
        <h3>{t('assets.title')} ({assets.length})</h3>
        {assets.length === 0 ? (
          <p>No assets added yet.</p>
        ) : (
          <table>
            <caption>Your assets</caption>
            <thead>
              <tr>
                <th scope="col">{t('assets.type')}</th>
                <th scope="col">{t('assets.value')}</th>
                <th scope="col">{t('assets.currency')}</th>
                <th scope="col">{t('assets.acquisitionDate')}</th>
                <th scope="col">Classification</th>
                <th scope="col">Actions</th>
              </tr>
            </thead>
            <tbody>
              {assets.map((asset) => (
                <tr key={asset.id}>
                  <td>{t(`assets.types.${asset.type}`)}</td>
                  <td>{asset.value}</td>
                  <td>{asset.currency}</td>
                  <td>{new Date(asset.acquisitionDate).toLocaleDateString()}</td>
                  <td>{asset.shafiClassification.replace(/_/g, ' ')}</td>
                  <td>
                    {onEditAsset && (
                      <button
                        type="button"
                        onClick={() => onEditAsset(asset.id)}
                        aria-label={`${t('common.edit')} ${asset.type} asset`}
                      >
                        {t('common.edit')}
                      </button>
                    )}
                    {onDeleteAsset && (
                      <button
                        type="button"
                        onClick={() => onDeleteAsset(asset.id)}
                        aria-label={`${t('common.delete')} ${asset.type} asset`}
                      >
                        {t('common.delete')}
                      </button>
                    )}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        )}
      </section>

      <section aria-label={t('liabilities.title')}>
        <h3>{t('liabilities.title')} ({liabilities.length})</h3>
        {liabilities.length === 0 ? (
          <p>No liabilities added yet.</p>
        ) : (
          <table>
            <caption>Your liabilities</caption>
            <thead>
              <tr>
                <th scope="col">{t('liabilities.type')}</th>
                <th scope="col">{t('liabilities.amount')}</th>
                <th scope="col">{t('liabilities.currency')}</th>
                <th scope="col">{t('liabilities.dueDate')}</th>
                <th scope="col">Actions</th>
              </tr>
            </thead>
            <tbody>
              {liabilities.map((liability) => (
                <tr key={liability.id}>
                  <td>{liability.type.replace(/_/g, ' ')}</td>
                  <td>{liability.amount}</td>
                  <td>{liability.currency}</td>
                  <td>{liability.dueDate ? new Date(liability.dueDate).toLocaleDateString() : '—'}</td>
                  <td>
                    {onEditLiability && (
                      <button
                        type="button"
                        onClick={() => onEditLiability(liability.id)}
                        aria-label={`${t('common.edit')} liability`}
                      >
                        {t('common.edit')}
                      </button>
                    )}
                    {onDeleteLiability && (
                      <button
                        type="button"
                        onClick={() => onDeleteLiability(liability.id)}
                        aria-label={`${t('common.delete')} liability`}
                      >
                        {t('common.delete')}
                      </button>
                    )}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        )}
      </section>
    </section>
  );
}
