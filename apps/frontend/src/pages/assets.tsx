import { useState, useEffect } from 'react';
import type { GetStaticProps, NextPage } from 'next';
import { serverSideTranslations } from 'next-i18next/serverSideTranslations';
import { useTranslation } from 'next-i18next';
import { AssetForm, AssetFormData } from '../components/assets/AssetForm';
import type { LiabilityFormData } from '../components/assets/LiabilityForm';
import { FinancialOverview } from '../components/assets/FinancialOverview';
import api from '../services/api';

interface Asset {
  id: string;
  type: string;
  value: string;
  currency: string;
  acquisitionDate: string;
  shafiClassification: string;
}

const AssetsPage: NextPage = () => {
  const { t } = useTranslation('common');
  const [assets, setAssets] = useState<Asset[]>([]);
  const [liabilities, setLiabilities] = useState<Array<LiabilityFormData & { id: string }>>([]);
  const [showForm, setShowForm] = useState(false);
  const [editingId, setEditingId] = useState<string | null>(null);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    Promise.all([api.get<Asset[]>('/api/assets'), api.get<Array<LiabilityFormData & { id: string }>>('/api/liabilities')])
      .then(([assetResponse, liabilityResponse]) => {
        setAssets(assetResponse.data);
        setLiabilities(liabilityResponse.data);
      }).catch(() => setError(t('common.error')));
  }, [t]);

  const handleSubmit = async (data: AssetFormData) => {
    setLoading(true);
    setError(null);
    try {
      if (editingId) {
        const res = await api.put<Asset>(`/api/assets/${editingId}`, data);
        setAssets((prev) => prev.map((a) => (a.id === editingId ? res.data : a)));
      } else {
        const res = await api.post<Asset>('/api/assets', data);
        setAssets((prev) => [res.data, ...prev]);
      }
      setShowForm(false);
      setEditingId(null);
    } catch {
      setError(t('common.error'));
    } finally {
      setLoading(false);
    }
  };

  const handleDelete = async (id: string) => {
    if (!confirm('Delete this asset?')) return;
    await api.delete(`/api/assets/${id}`);
    setAssets((prev) => prev.filter((a) => a.id !== id));
  };

  const handleEdit = (id: string) => {
    setEditingId(id);
    setShowForm(true);
  };

  const editingAsset = assets.find((a) => a.id === editingId);

  return (
    <main>
      <h1>{t('assets.title')}</h1>

      {error && <p role="alert">{error}</p>}

      <button type="button" onClick={() => { setShowForm(true); setEditingId(null); }}>
        {t('assets.add')}
      </button>

      {showForm && (
        <AssetForm
          key={editingId ?? 'new'}
          initialData={editingAsset}
          onSubmit={handleSubmit}
          onCancel={() => { setShowForm(false); setEditingId(null); }}
          loading={loading}
        />
      )}

      <FinancialOverview
        assets={assets}
        liabilities={liabilities}
        onEditAsset={handleEdit}
        onDeleteAsset={handleDelete}
      />
    </main>
  );
};

export const getStaticProps: GetStaticProps = async ({ locale }) => ({
  props: { ...(await serverSideTranslations(locale ?? 'en', ['common'])) },
});

export default AssetsPage;
