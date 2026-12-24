import 'reflect-metadata';
import { DataSource } from 'typeorm';
import { env } from './env';
import { logger } from './logger';

export const AppDataSource = new DataSource({
  type: 'postgres',
  url: env.database.url,
  synchronize: false,
  logging: env.nodeEnv === 'development',
  entities: [__dirname + '/../models/*.entity{.ts,.js}'],
  migrations: [__dirname + '/../migrations/*{.ts,.js}'],
  subscribers: [],
});

export async function initDatabase(): Promise<void> {
  try {
    await AppDataSource.initialize();
    logger.info('Database connection established');
    await AppDataSource.runMigrations();
    logger.info('Migrations applied');
  } catch (err) {
    logger.error('Database initialization failed', { error: err });
    throw err;
  }
}
