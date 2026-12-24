import { config } from 'dotenv';
import { resolve } from 'path';

// Shell variables win; local files override the corresponding defaults.
config({ path: [
  resolve(__dirname, '../../.env.local'),
  resolve(__dirname, '../../../../.env.local'),
  resolve(__dirname, '../../.env'),
  resolve(__dirname, '../../../../.env'),
] });

function required(key: string): string {
  const val = process.env[key];
  if (!val) throw new Error(`Missing required environment variable: ${key}`);
  return val;
}

function optional(key: string, fallback: string): string {
  return process.env[key] ?? fallback;
}

export const env = {
  nodeEnv: optional('NODE_ENV', 'development'),
  port: parseInt(optional('PORT', '3001'), 10),
  frontendUrl: optional('FRONTEND_URL', 'http://localhost:3000'),

  database: {
    url: optional(
      'DATABASE_URL',
      'postgresql://izakat:izakat_dev_password@localhost:5432/izakat_dev',
    ),
  },

  redis: {
    url: optional('REDIS_URL', 'redis://localhost:6379'),
  },

  jwt: {
    secret: optional('JWT_SECRET', 'dev-secret-change-in-production'),
    expiresIn: optional('JWT_EXPIRES_IN', '15m'),
    refreshExpiresIn: optional('JWT_REFRESH_EXPIRES_IN', '7d'),
  },

  oauth2: {
    clientId: optional('OAUTH2_CLIENT_ID', ''),
    clientSecret: optional('OAUTH2_CLIENT_SECRET', ''),
    callbackUrl: optional('OAUTH2_CALLBACK_URL', 'http://localhost:3001/api/auth/callback'),
  },

  sentry: {
    dsn: optional('SENTRY_DSN', ''),
  },

  nisab: {
    goldGrams: parseFloat(optional('NISAB_GOLD_GRAMS', '85')),
    silverGrams: parseFloat(optional('NISAB_SILVER_GRAMS', '595')),
  },
} as const;

export function validateEnv(): void {
  if (env.nodeEnv === 'production') {
    required('JWT_SECRET');
    required('DATABASE_URL');
    required('REDIS_URL');
  }
}
