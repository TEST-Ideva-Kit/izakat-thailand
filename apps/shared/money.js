'use strict';

const SCALE = 8;
const FACTOR = 10n ** BigInt(SCALE);
const MAX_UNITS = 10n ** 20n - 1n;
const DECIMAL = /^(?:0|[1-9]\d*)(?:\.\d{1,8})?$/;

function parseMoney(value) {
  let text = typeof value === 'number' ? String(value) : value;
  if (typeof value === 'number' && /^\d(?:\.\d+)?e-[1-8]$/.test(text)) {
    const [coefficient, exponent] = text.split('e-');
    text = `0.${'0'.repeat(Number(exponent) - 1)}${coefficient.replace('.', '')}`;
  }
  const [integerPart = ''] = typeof text === 'string' ? text.split('.') : [];
  if (typeof text !== 'string' || integerPart.length > 12 || !DECIMAL.test(text)) {
    throw new TypeError('Money must be a non-negative decimal with at most 8 fractional digits');
  }

  const [whole, fractional = ''] = text.split('.');
  const units = BigInt(whole) * FACTOR + BigInt((fractional + '0'.repeat(SCALE)).slice(0, SCALE));
  if (units > MAX_UNITS) throw new RangeError('Money exceeds decimal(20,8)');
  return units;
}

function formatMoney(units) {
  if (typeof units !== 'bigint' || units < 0n || units > MAX_UNITS) {
    throw new RangeError('Money units are outside decimal(20,8)');
  }
  return formatAmount(units, SCALE, false);
}

function formatAmount(units, decimals = 2, fixed = true) {
  if (typeof units !== 'bigint' || !Number.isInteger(decimals) || decimals < 0 || decimals > SCALE) {
    throw new RangeError('Money amount is invalid');
  }
  const sign = units < 0n ? '-' : '';
  const absolute = units < 0n ? -units : units;
  const divisor = 10n ** BigInt(SCALE - decimals);
  const rounded = (absolute + divisor / 2n) / divisor;
  const outputFactor = 10n ** BigInt(decimals);
  const whole = rounded / outputFactor;
  const fractional = (rounded % outputFactor).toString().padStart(decimals, '0');
  const renderedFraction = fixed ? fractional : fractional.replace(/0+$/, '');
  return renderedFraction ? `${sign}${whole}.${renderedFraction}` : `${sign}${whole}`;
}

function roundMoney(units, decimals = 2) {
  if (!Number.isInteger(decimals) || decimals < 0 || decimals > SCALE) {
    throw new RangeError('Money rounding scale must be between 0 and 8');
  }
  const divisor = 10n ** BigInt(SCALE - decimals);
  return ((units + divisor / 2n) / divisor) * divisor;
}

function multiplyRatio(units, numerator, denominator) {
  if (!Number.isInteger(numerator) || !Number.isInteger(denominator) || denominator <= 0) {
    throw new TypeError('Money ratio must use positive integer denominator');
  }
  return (units * BigInt(numerator)) / BigInt(denominator);
}

module.exports = { SCALE, FACTOR, MAX_UNITS, parseMoney, formatMoney, formatAmount, roundMoney, multiplyRatio };
