import { useState } from 'react';
import { useTranslation } from 'next-i18next';

export interface LiabilityFormData {
  type: string;
  amount: string;
  currency: string;
  dueDate?: string;
  notes?: string;
}

interface LiabilityFormProps {
  initialData?: Partial<LiabilityFormData>;
  onSubmit: (data: LiabilityFormData) => Promise<void>;
  onCancel?: () => void;
  loading?: boolean;
}

const LIABILITY_TYPES = ['personal_debt', 'mortgage', 'business_debt', 'other'];
const CURRENCIES = ['USD', 'THB', 'MYR', 'SGD', 'EUR', 'GBP', 'AED', 'SAR'];

export function LiabilityForm({ initialData, onSubmit, onCancel, loading = false }: LiabilityFormProps) {
  const { t } = useTranslation('common');
  const [form, setForm] = useState<LiabilityFormData>({
    type: initialData?.type ?? 'personal_debt',
    amount: initialData?.amount ?? '0',
    currency: initialData?.currency ?? 'USD',
    dueDate: initialData?.dueDate ?? '',
    notes: initialData?.notes ?? '',
  });

  const handleChange = (key: keyof LiabilityFormData, value: unknown) =>
    setForm((prev) => ({ ...prev, [key]: value }));

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    await onSubmit(form);
  };

  return (
    <form onSubmit={handleSubmit} aria-label={initialData ? t('liabilities.edit') : t('liabilities.add')}>
      <label htmlFor="liabilityType">
        {t('liabilities.type')}
        <select
          id="liabilityType"
          value={form.type}
          onChange={(e) => handleChange('type', e.target.value)}
          required
        >
          {LIABILITY_TYPES.map((type) => (
            <option key={type} value={type}>
              {type.replace(/_/g, ' ')}
            </option>
          ))}
        </select>
      </label>

      <label htmlFor="liabilityAmount">
        {t('liabilities.amount')}
        <input
          id="liabilityAmount"
          type="number"
          min="0"
          step="0.00000001"
          value={form.amount}
          onChange={(e) => handleChange('amount', e.target.value)}
          required
          aria-required="true"
        />
      </label>

      <label htmlFor="liabilityCurrency">
        {t('liabilities.currency')}
        <select
          id="liabilityCurrency"
          value={form.currency}
          onChange={(e) => handleChange('currency', e.target.value)}
        >
          {CURRENCIES.map((c) => (
            <option key={c} value={c}>{c}</option>
          ))}
        </select>
      </label>

      <label htmlFor="liabilityDueDate">
        {t('liabilities.dueDate')}
        <input
          id="liabilityDueDate"
          type="date"
          value={form.dueDate}
          onChange={(e) => handleChange('dueDate', e.target.value)}
        />
      </label>

      <label htmlFor="liabilityNotes">
        Notes
        <textarea
          id="liabilityNotes"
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
