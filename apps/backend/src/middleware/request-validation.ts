import { AppError } from './error-handler';
import { formatMoney, parseMoney } from '../../../shared/money';

export function requireObject(value: unknown): Record<string, unknown> {
  if (!value || typeof value !== 'object' || Array.isArray(value)) {
    throw new AppError(400, 'Request body must be an object');
  }
  return value as Record<string, unknown>;
}

export function rejectUnknownKeys(body: Record<string, unknown>, allowed: readonly string[]): void {
  const unknown = Object.keys(body).find((key) => !allowed.includes(key));
  if (unknown) throw new AppError(400, `Unsupported field: ${unknown}`);
}

export function requiredEnum<T extends string>(value: unknown, values: readonly T[], field: string): T {
  if (typeof value !== 'string' || !values.includes(value as T)) {
    throw new AppError(400, `Invalid ${field}`);
  }
  return value as T;
}

export function optionalEnum<T extends string>(value: unknown, values: readonly T[], field: string): T | undefined {
  return value === undefined ? undefined : requiredEnum(value, values, field);
}

export function requiredMoney(value: unknown, field: string): string {
  if (typeof value !== 'string' && typeof value !== 'number') {
    throw new AppError(400, `Invalid ${field}`);
  }
  try {
    return formatMoney(parseMoney(value));
  } catch {
    throw new AppError(400, `Invalid ${field}`);
  }
}

export function optionalMoney(value: unknown, field: string): string | undefined {
  return value === undefined ? undefined : requiredMoney(value, field);
}

export function requiredDate(value: unknown, field: string): Date {
  if (typeof value !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(value)) {
    throw new AppError(400, `Invalid ${field}`);
  }
  const date = new Date(`${value}T00:00:00.000Z`);
  if (Number.isNaN(date.getTime()) || date.toISOString().slice(0, 10) !== value) {
    throw new AppError(400, `Invalid ${field}`);
  }
  return date;
}

export function optionalDate(value: unknown, field: string): Date | null | undefined {
  if (value === undefined) return undefined;
  if (value === null || value === '') return null;
  return requiredDate(value, field);
}

export function optionalText(value: unknown, field: string): string | undefined {
  if (value === undefined) return undefined;
  if (typeof value !== 'string') throw new AppError(400, `Invalid ${field}`);
  return value;
}

export function optionalBoolean(value: unknown, field: string): boolean | undefined {
  if (value === undefined) return undefined;
  if (typeof value !== 'boolean') throw new AppError(400, `Invalid ${field}`);
  return value;
}
