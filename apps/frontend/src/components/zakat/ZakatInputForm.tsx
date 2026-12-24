import { useState } from 'react';
import { useTranslation } from 'next-i18next';
import type { CalculateZakatRequest, NisabPreference } from '../../types/zakat';

interface ZakatInputFormProps {
  onSubmit: (data: CalculateZakatRequest) => Promise<void>;
  loading?: boolean;
}

export function ZakatInputForm({ onSubmit, loading = false }: ZakatInputFormProps) {
  const { t } = useTranslation('common');
  const [nisabPreference, setNisabPreference] = useState<NisabPreference>('gold');
  const [currency, setCurrency] = useState('USD');
  const [goldPrice, setGoldPrice] = useState('');
  const [silverPrice, setSilverPrice] = useState('');

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    await onSubmit({
      nisabPreference,
      currency,
      goldPricePerGram: goldPrice || undefined,
      silverPricePerGram: silverPrice || undefined,
    });
  };

  return (
    <form onSubmit={handleSubmit} aria-label={t('zakat.calculate')}>
      <p role="note">Synthetic prototype only. USD calculations only; no approved obligation is produced.</p>
      <fieldset>
        <legend>{t('zakat.nisab')}</legend>

        <label htmlFor="nisabPreference">
          Nisab Standard
          <select
            id="nisabPreference"
            value={nisabPreference}
            onChange={(e) => setNisabPreference(e.target.value as NisabPreference)}
            aria-describedby="nisabNote"
          >
            <option value="gold">Gold (85g)</option>
            <option value="silver">Silver (595g)</option>
          </select>
        </label>

        <p id="nisabNote" role="note">
          {t('guidance.nisabNote')}
        </p>
      </fieldset>

      <fieldset>
        <legend>Currency & Prices</legend>

        <label htmlFor="currency">
          Currency
          <select
            id="currency"
            value={currency}
            onChange={(e) => setCurrency(e.target.value)}
          >
            <option value="USD">USD</option>
          </select>
        </label>

        <label htmlFor="goldPrice">
          Gold Price per Gram (USD)
          <input
            required={nisabPreference === 'gold'}
            id="goldPrice"
            type="number"
            min="0"
            step="0.00000001"
            value={goldPrice}
            onChange={(e) => setGoldPrice(e.target.value)}
            placeholder="e.g. 60.00"
            aria-describedby="goldPriceHint"
          />
          <span id="goldPriceHint">A positive price for the selected standard is required.</span>
        </label>

        <label htmlFor="silverPrice">
          Silver Price per Gram (USD)
          <input
            required={nisabPreference === 'silver'}
            id="silverPrice"
            type="number"
            min="0"
            step="0.00000001"
            value={silverPrice}
            onChange={(e) => setSilverPrice(e.target.value)}
            placeholder="e.g. 0.80"
          />
        </label>
      </fieldset>

      <p role="note">{t('guidance.disclaimer')}</p>

      <button type="submit" disabled={loading} aria-busy={loading}>
        {loading ? t('common.loading') : t('zakat.calculate')}
      </button>
    </form>
  );
}
