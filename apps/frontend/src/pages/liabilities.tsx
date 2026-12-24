import { useState, useEffect } from 'react';
import type { GetStaticProps, NextPage } from 'next';
import { serverSideTranslations } from 'next-i18next/serverSideTranslations';
import { useTranslation } from 'next-i18next';
import { LiabilityForm, LiabilityFormData } from '../components/assets/LiabilityForm';
import api from '../services/api';

interface Liability {
  id: string;
  type: string;
  amount: string;
  currency: string;
  dueDate?: string;
}

const LiabilitiesPage: NextPage = () => {
  const { t } = useTranslation('common');
  const [liabilities, setLiabilities] = useState<Liability[]>([]);
  const [showForm, setShowForm] = useState(false);
  const [editingId, setEditingId] = useState<string | null>(null);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    api.get<Liability[]>('/api/liabilities').then((r) => setLiabilities(r.data)).catch(() => setError(t('common.error')));
  }, [t]);

  const handleSubmit = async (data: LiabilityFormData) => {
    setLoading(true);
    setError(null);
    try {
      if (editingId) {
        const res = await api.put<Liability>(`/api/liabilities/${editingId}`, data);
        setLiabilities((prev) => prev.map((l) => (l.id === editingId ? res.data : l)));
      } else {
        const res = await api.post<Liability>('/api/liabilities', data);
        setLiabilities((prev) => [res.data, ...prev]);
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
    if (!confirm('Delete this liability?')) return;
    await api.delete(`/api/liabilities/${id}`);
    setLiabilities((prev) => prev.filter((l) => l.id !== id));
  };

  const editingLiability = liabilities.find((l) => l.id === editingId);

  return (
    <main>
      <h1>{t('liabilities.title')}</h1>

      {error && <p role="alert">{error}</p>}

      <button type="button" onClick={() => { setShowForm(true); setEditingId(null); }}>
        {t('liabilities.add')}
      </button>

      {showForm && (
        <LiabilityForm
          key={editingId ?? 'new'}
          initialData={editingLiability}
          onSubmit={handleSubmit}
          onCancel={() => { setShowForm(false); setEditingId(null); }}
          loading={loading}
        />
      )}

      {liabilities.length === 0 ? (
        <p>No liabilities added yet.</p>
      ) : (
        <table>
          <caption>{t('liabilities.title')}</caption>
          <thead>
            <tr>
              <th>{t('liabilities.type')}</th>
              <th>{t('liabilities.amount')}</th>
              <th>{t('liabilities.currency')}</th>
              <th>{t('liabilities.dueDate')}</th>
              <th>Actions</th>
            </tr>
          </thead>
          <tbody>
            {liabilities.map((l) => (
              <tr key={l.id}>
                <td>{l.type.replace(/_/g, ' ')}</td>
                <td>{l.amount}</td>
                <td>{l.currency}</td>
                <td>{l.dueDate ? new Date(l.dueDate).toLocaleDateString() : '—'}</td>
                <td>
                  <button type="button" onClick={() => { setEditingId(l.id); setShowForm(true); }}>
                    {t('common.edit')}
                  </button>
                  <button type="button" onClick={() => handleDelete(l.id)}>
                    {t('common.delete')}
                  </button>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      )}
    </main>
  );
};

export const getStaticProps: GetStaticProps = async ({ locale }) => ({
  props: { ...(await serverSideTranslations(locale ?? 'en', ['common'])) },
});

export default LiabilitiesPage;
