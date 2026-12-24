import { useState } from 'react';
import { useTranslation } from 'next-i18next';

export interface AssetFormData {
  type: string;
  value: string;
  currency: string;
  acquisitionDate: string;
  quantityGrams?: string;
  shafiClassification?: string;
  isPersonalUse?: boolean;
  notes?: string;
}

interface AssetFormProps {
  initialData?: Partial<AssetFormData>;
  onSubmit: (data: AssetFormData) => Promise<void>;
  onCancel?: () => void;
  loading?: boolean;
}

const ASSET_TYPES = ['cash', 'gold', 'silver', 'stocks', 'business', 'property'];
const CURRENCIES = ['USD', 'THB', 'MYR', 'SGD', 'EUR', 'GBP', 'AED', 'SAR'];

export function AssetForm({ initialData, onSubmit, onCancel, loading = false }: AssetFormProps) {
  const { t } = useTranslation('common');
  const [form, setForm] = useState<AssetFormData>({
    type: initialData?.type ?? 'cash',
    value: initialData?.value ?? '0',
    currency: initialData?.currency ?? 'USD',
    acquisitionDate: initialData?.acquisitionDate ?? new Date().toISOString().split('T')[0],
    quantityGrams: initialData?.quantityGrams,
    shafiClassification: initialData?.shafiClassification ?? 'zakatable',
    isPersonalUse: initialData?.isPersonalUse ?? false,
    notes: initialData?.notes ?? '',
  });

  const handleChange = (key: keyof AssetFormData, value: unknown) =>
    setForm((prev) => ({ ...prev, [key]: value }));

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    await onSubmit(form);
  };

  const showGrams = form.type === 'gold' || form.type === 'silver';

  return (
    <form onSubmit={handleSubmit} aria-label={initialData ? t('assets.edit') : t('assets.add')}>
      <label htmlFor="assetType">
        {t('assets.type')}
        <select
          id="assetType"
          value={form.type}
          onChange={(e) => handleChange('type', e.target.value)}
          required
        >
          {ASSET_TYPES.map((type) => (
            <option key={type} value={type}>
              {t(`assets.types.${type}`)}
            </option>
          ))}
        </select>
      </label>

      <label htmlFor="assetValue">
        {t('assets.value')}
        <input
          id="assetValue"
          type="number"
          min="0"
          step="0.00000001"
          value={form.value}
          onChange={(e) => handleChange('value', e.target.value)}
          required
          aria-required="true"
        />
      </label>

      <label htmlFor="assetCurrency">
        {t('assets.currency')}
        <select
          id="assetCurrency"
          value={form.currency}
          onChange={(e) => handleChange('currency', e.target.value)}
        >
          {CURRENCIES.map((c) => (
            <option key={c} value={c}>{c}</option>
          ))}
        </select>
      </label>

      {showGrams && (
        <label htmlFor="quantityGrams">
          Quantity (grams)
          <input
            id="quantityGrams"
            type="number"
            min="0"
            step="0.001"
            value={form.quantityGrams ?? ''}
            onChange={(e) => handleChange('quantityGrams', e.target.value)}
          />
        </label>
      )}

      <label htmlFor="acquisitionDate">
        {t('assets.acquisitionDate')}
        <input
          id="acquisitionDate"
          type="date"
          value={form.acquisitionDate}
          onChange={(e) => handleChange('acquisitionDate', e.target.value)}
          required
          aria-required="true"
        />
      </label>

      <label htmlFor="shafiClass">
        Shafi&apos;i Classification
        <select
          id="shafiClass"
          value={form.shafiClassification}
          onChange={(e) => handleChange('shafiClassification', e.target.value)}
        >
          <option value="zakatable">Zakatable</option>
          <option value="investment_property">Investment Property</option>
          <option value="personal_residence">Personal Residence (Exempt)</option>
          <option value="exempt">Exempt</option>
        </select>
      </label>

      <label htmlFor="isPersonalUse">
        <input
          id="isPersonalUse"
          type="checkbox"
          checked={form.isPersonalUse}
          onChange={(e) => handleChange('isPersonalUse', e.target.checked)}
        />
        Personal use (gold/silver jewellery)
      </label>

      <label htmlFor="assetNotes">
        {/* Notes are optional */}
        Notes
        <textarea
          id="assetNotes"
          value={form.notes}
          onChange={(e) => handleChange('notes', e.target.value)}
          rows={2}
        />
      </label>

      <div>
        <button type="submit" disabled={loading} aria-busy={loading}>
          {loading ? t('common.loading') : t('common.save')}
        </button>
        {onCancel && (
          <button type="button" onClick={onCancel}>
            {t('common.cancel')}
          </button>
        )}
      </div>
    </form>
  );
}
