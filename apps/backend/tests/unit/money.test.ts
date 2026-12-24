import { FACTOR, formatAmount, formatMoney, multiplyRatio, parseMoney, roundMoney } from '../../../shared/money';

describe('money', () => {
  it('accepts numeric scale-eight values without rounding smaller values', () => {
    expect(formatMoney(parseMoney(0.00000001))).toBe('0.00000001');
    expect(formatMoney(parseMoney(0.00000012))).toBe('0.00000012');
    expect(() => parseMoney(0.000000001)).toThrow();
  });
  it('adds decimal strings without floating point loss', () => {
    expect(formatMoney(parseMoney('0.1') + parseMoney('0.2'))).toBe('0.3');
  });

  it('rounds half up only at the requested output boundary', () => {
    expect(formatMoney(roundMoney(multiplyRatio(parseMoney('5100'), 25, 1000)))).toBe('127.5');
  });

  it('preserves the maximum decimal(20,8) value', () => {
    const value = '999999999999.99999999';
    expect(formatMoney(parseMoney(value))).toBe(value);
  });

  it.each(['-1', '1.123456789', '1e3', 'NaN', '', ' 1'])('rejects invalid money %s', (value) => {
    expect(() => parseMoney(value)).toThrow();
  });

  it('formats an aggregate without permitting it to be persisted as money', () => {
    expect(formatAmount(1_000_000_000_000n * FACTOR)).toBe('1000000000000.00');
    expect(() => formatMoney(1_000_000_000_000n * FACTOR)).toThrow();
  });

  it('rounds signed display amounts to two fixed decimals', () => {
    expect(formatAmount(-parseMoney('0.125'))).toBe('-0.13');
  });

  it('bounds input before converting it to bigint', () => {
    expect(() => parseMoney('9'.repeat(13))).toThrow();
  });
});
