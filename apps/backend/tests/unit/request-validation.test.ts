import { AppError } from '../../src/middleware/error-handler';
import { requiredDate, requiredMoney, requiredEnum } from '../../src/middleware/request-validation';

function expectInputError(action: () => unknown): void {
  expect(action).toThrow(AppError);
}

describe('request validation', () => {
  it('normalizes decimal(20,8) money at the request boundary', () => {
    expect(requiredMoney('1.23000000', 'value')).toBe('1.23');
    expect(requiredMoney(0.1, 'value')).toBe('0.1');
    expect(requiredMoney(0.00000001, 'value')).toBe('0.00000001');
  });

  it('rejects malformed, negative, and over-precision money', () => {
    expectInputError(() => requiredMoney('-1', 'value'));
    expectInputError(() => requiredMoney('1.123456789', 'value'));
    expectInputError(() => requiredMoney('not-money', 'value'));
    expectInputError(() => requiredMoney(0.000000001, 'value'));
  });

  it('accepts real ISO dates and rejects impossible calendar dates', () => {
    expect(requiredDate('2026-11-07', 'acquisitionDate').toISOString()).toBe('2026-11-07T00:00:00.000Z');
    expectInputError(() => requiredDate('2026-02-29', 'acquisitionDate'));
  });

  it('only accepts declared enum values', () => {
    expect(requiredEnum('USD', ['USD', 'THB'] as const, 'currency')).toBe('USD');
    expectInputError(() => requiredEnum('EUR', ['USD', 'THB'] as const, 'currency'));
  });
});
