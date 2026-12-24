import { env, validateEnv } from './config/env';
import { initDatabase } from './config/database';
import { initRedis } from './config/redis';
import { initSentry } from './config/sentry';
import { logger } from './config/logger';
import app from './app';

validateEnv();
initSentry();

async function start(): Promise<void> {
  await initDatabase();
  await initRedis();
  app.listen(env.port, () => {
    logger.info(`Backend running on port ${env.port}`);
  });
}

void start().catch((err) => {
  logger.error('Failed to start server', { error: err });
  process.exit(1);
});

