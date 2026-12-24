import request from 'supertest';
import app from '../../src/app';
import { AppDataSource } from '../../src/config/database';
import { Asset, AssetType, ShafiClassification } from '../../src/models/asset.entity';
import { UserProfile } from '../../src/models/user-profile.entity';
import { ZakatCalculation } from '../../src/models/zakat-calculation.entity';
import { signToken } from '../../src/middleware/auth';
import { Role } from '../../src/middleware/rbac';
import { resetTestDatabase, startTestDatabase, stopTestDatabase } from '../support/test-database';

const userId = '00000000-0000-4000-8000-000000000001';
const otherUserId = '00000000-0000-4000-8000-000000000002';
const token = signToken({ sub: userId, email: 'owner@example.com', role: Role.USER, mfaVerified: true });
const otherToken = signToken({ sub: otherUserId, email: 'other@example.com', role: Role.USER, mfaVerified: true });

async function seedUser(id: string, email: string): Promise<void> {
  await AppDataSource.getRepository(UserProfile).save({ id, email, name: email });
}

async function seedAsset(currency = 'USD'): Promise<void> {
  await AppDataSource.getRepository(Asset).save({
    userId,
    type: AssetType.CASH,
    value: '10000',
    currency,
    acquisitionDate: new Date('2025-01-01T00:00:00.000Z'),
    hawlStartDate: new Date('2025-01-01T00:00:00.000Z'),
    shafiClassification: ShafiClassification.ZAKATABLE,
    isPersonalUse: false,
  });
}

describe('calculation API', () => {
  beforeAll(startTestDatabase);
  afterAll(stopTestDatabase);

  beforeEach(async () => {
    await resetTestDatabase();
    await seedUser(userId, 'owner@example.com');
    await seedUser(otherUserId, 'other@example.com');
  });

  it('saves a USD-only provisional calculation with an explicit positive price', async () => {
    await seedAsset();
    const response = await request(app)
      .post('/api/calculations')
      .set('Authorization', `Bearer ${token}`)
      .send({ nisabPreference: 'gold', currency: 'USD', goldPricePerGram: '60' });

    expect(response.status).toBe(201);
    expect(response.body).toMatchObject({
      userId,
      currency: 'USD',
      status: 'pending',
      breakdown: { provisional: true, policyId: 'provisional-2026.1' },
    });
    expect(response.body).toHaveProperty('id');
    expect(await AppDataSource.getRepository(ZakatCalculation).count()).toBe(1);
  });

  it.each([
    [{ nisabPreference: 'gold', currency: 'USD' }],
    [{ nisabPreference: 'gold', currency: 'USD', goldPricePerGram: '0' }],
    [{ nisabPreference: 'gold', currency: 'THB', goldPricePerGram: '60' }],
  ])('rejects unsupported calculation input without saving a result', async (body) => {
    await seedAsset();
    const response = await request(app).post('/api/calculations').set('Authorization', `Bearer ${token}`).send(body);
    expect(response.status).toBe(400);
    expect(await AppDataSource.getRepository(ZakatCalculation).count()).toBe(0);
  });

  it('rejects non-USD records instead of relabelling them', async () => {
    await seedAsset('THB');
    const response = await request(app)
      .post('/api/calculations')
      .set('Authorization', `Bearer ${token}`)
      .send({ nisabPreference: 'gold', currency: 'USD', goldPricePerGram: '60' });
    expect(response.status).toBe(400);
    expect(await AppDataSource.getRepository(ZakatCalculation).count()).toBe(0);
  });

  it('keeps a calculation private to its owner', async () => {
    await seedAsset();
    const created = await request(app)
      .post('/api/calculations')
      .set('Authorization', `Bearer ${token}`)
      .send({ nisabPreference: 'gold', currency: 'USD', goldPricePerGram: '60' });
    expect(created.status).toBe(201);

    const response = await request(app)
      .get(`/api/calculations/${created.body.id}`)
      .set('Authorization', `Bearer ${otherToken}`);
    expect(response.status).toBe(404);
  });
});
