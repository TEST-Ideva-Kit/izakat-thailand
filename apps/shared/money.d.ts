export const SCALE: number;
export const FACTOR: bigint;
export const MAX_UNITS: bigint;
export function parseMoney(value: string | number): bigint;
export function formatMoney(units: bigint): string;
export function formatAmount(units: bigint, decimals?: number): string;
export function roundMoney(units: bigint, decimals?: number): bigint;
export function multiplyRatio(units: bigint, numerator: number, denominator: number): bigint;
