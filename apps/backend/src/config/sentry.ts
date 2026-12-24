import * as Sentry from '@sentry/node';
import { env } from './env';

export function initSentry(): void {
  if (!env.sentry.dsn) return;

  Sentry.init({
    dsn: env.sentry.dsn,
    environment: env.nodeEnv,
    tracesSampleRate: env.nodeEnv === 'production' ? 0.2 : 1.0,
  });
}

export { Sentry };
