import '@testing-library/jest-dom';
import { render, screen, within } from '@testing-library/react';
import { FinancialOverview } from '../src/components/assets/FinancialOverview';
import { AssetForm } from '../src/components/assets/AssetForm';
import userEvent from '@testing-library/user-event';

jest.mock('next-i18next', () => ({ useTranslation: () => ({ t: (key: string) => key }) }));

const asset = (id: string, value: string, currency = 'USD') => ({
  id, value, currency, type: 'cash', acquisitionDate: '2025-01-01', shafiClassification: 'zakatable',
});

it('sums database decimal strings exactly and keeps currencies separate', () => {
  render(<FinancialOverview
    assets={[asset('a', '100.00000000'), asset('b', '200.00000000'), asset('c', '3500', 'THB')]}
    liabilities={[{ id: 'd', type: 'personal_debt', amount: '0.3', currency: 'USD' }]}
  />);
  const usd = within(screen.getByRole('group', { name: 'USD summary' }));
  expect(usd.getByText('USD 300.00')).toBeInTheDocument();
  expect(usd.getByText('USD 299.70')).toBeInTheDocument();
  expect(within(screen.getByRole('group', { name: 'THB summary' })).getAllByText('THB 3500.00')).toHaveLength(2);
  expect(screen.queryByText(/NaN/)).not.toBeInTheDocument();
});

it('rounds only after summing and preserves large stored decimal values', () => {
  render(<FinancialOverview assets={[asset('a', '0.005'), asset('b', '0.005'), asset('c', '999999999999.99999999', 'THB')]} liabilities={[]} />);
  expect(within(screen.getByRole('group', { name: 'USD summary' })).getAllByText('USD 0.01')).toHaveLength(2);
  expect(within(screen.getByRole('group', { name: 'THB summary' })).getAllByText('THB 1000000000000.00')).toHaveLength(2);
});

it('shows invalid stored money as unavailable rather than zero or NaN', () => {
  render(<FinancialOverview assets={[asset('a', 'invalid')]} liabilities={[]} />);
  expect(screen.getByRole('alert')).toHaveTextContent('Totals unavailable');
  expect(screen.queryByRole('group', { name: 'USD summary' })).not.toBeInTheDocument();
  expect(screen.queryByText(/NaN/)).not.toBeInTheDocument();
});

it('submits a precise amount without converting it to a JavaScript number', async () => {
  const onSubmit = jest.fn().mockResolvedValue(undefined);
  render(<AssetForm initialData={{ value: '999999999999.12345678' }} onSubmit={onSubmit} />);
  await userEvent.click(screen.getByRole('button', { name: 'common.save' }));
  expect(onSubmit).toHaveBeenCalledWith(expect.objectContaining({ value: '999999999999.12345678' }));
});
