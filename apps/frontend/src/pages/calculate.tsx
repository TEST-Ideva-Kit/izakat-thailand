import { useState } from 'react';
import type { GetStaticProps, NextPage } from 'next';
import { serverSideTranslations } from 'next-i18next/serverSideTranslations';
import { useTranslation } from 'next-i18next';
import { ZakatInputForm } from '../components/zakat/ZakatInputForm';
import { CalculationBreakdown } from '../components/zakat/CalculationBreakdown';
import type { ZakatCalculation, CalculateZakatRequest } from '../types/zakat';
import api from '../services/api';

const CalculatePage: NextPage = () => {
  const { t } = useTranslation('common');
  const [calculation, setCalculation] = useState<ZakatCalculation | null>(null);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const handleCalculate = async (data: CalculateZakatRequest) => {
    setLoading(true);
    setError(null);
    try {
      const response = await api.post<ZakatCalculation>('/api/calculations', data);
      setCalculation(response.data);
    } catch (err: unknown) {
      const message = err instanceof Error ? err.message : t('common.error');
      setError(message);
    } finally {
      setLoading(false);
    }
  };

  return (
    <main>
      <h1>{t('zakat.calculate')}</h1>

      {error && (
        <p role="alert" aria-live="assertive">
          {error}
        </p>
      )}

      <ZakatInputForm onSubmit={handleCalculate} loading={loading} />

      {calculation && <CalculationBreakdown calculation={calculation} />}
    </main>
  );
};

export const getStaticProps: GetStaticProps = async ({ locale }) => ({
  props: {
    ...(await serverSideTranslations(locale ?? 'en', ['common'])),
  },
});

export default CalculatePage;
