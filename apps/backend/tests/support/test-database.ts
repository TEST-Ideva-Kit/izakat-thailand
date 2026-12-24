import { AppDataSource } from '../../src/config/database';
import { randomUUID } from 'crypto';
import { Asset } from '../../src/models/asset.entity';
import { Liability } from '../../src/models/liability.entity';
import { UserProfile } from '../../src/models/user-profile.entity';
import { ZakatCalculation } from '../../src/models/zakat-calculation.entity';

function testDatabaseUrl(): string {
  const url = process.env.TEST_DATABASE_URL;
  if (!url) throw new Error('TEST_DATABASE_URL must be set');
  const parsed = new URL(url);
  const database = decodeURIComponent(parsed.pathname).replace(/^\//, '');
  if (!['postgres:', 'postgresql:'].includes(parsed.protocol) || !database.endsWith('_test')) {
    throw new Error('TEST_DATABASE_URL must use postgres and name a database ending in _test');
  }
  return url;
}

const schema = `jest_${randomUUID().replace(/-/g, '')}`;

export async function startTestDatabase(): Promise<void> {
  if (AppDataSource.isInitialized) await AppDataSource.destroy();
  AppDataSource.setOptions({
    url: testDatabaseUrl(),
    schema: 'public',
    synchronize: false,
    dropSchema: false,
    migrations: [],
    logging: false,
  });
  await AppDataSource.initialize();
  await AppDataSource.query(`CREATE SCHEMA "${schema}"`);
  await AppDataSource.destroy();

  AppDataSource.setOptions({
    url: testDatabaseUrl(),
    schema,
    synchronize: true,
    dropSchema: false,
    migrations: [],
    logging: false,
  });
  await AppDataSource.initialize();
}

export async function resetTestDatabase(): Promise<void> {
  await AppDataSource.createQueryBuilder().delete().from(ZakatCalculation).execute();
  await AppDataSource.createQueryBuilder().delete().from(Liability).execute();
  await AppDataSource.createQueryBuilder().delete().from(Asset).execute();
  await AppDataSource.createQueryBuilder().delete().from(UserProfile).execute();
}

export async function stopTestDatabase(): Promise<void> {
  if (!AppDataSource.isInitialized) return;
  await AppDataSource.query(`DROP SCHEMA IF EXISTS "${schema}" CASCADE`);
  await AppDataSource.destroy();
}
