import request from 'supertest';
import app from '../../src/app';
import { AppDataSource } from '../../src/config/database';
import { Asset } from '../../src/models/asset.entity';
import { Liability } from '../../src/models/liability.entity';
import { UserProfile } from '../../src/models/user-profile.entity';
import { signToken } from '../../src/middleware/auth';
import { Role } from '../../src/middleware/rbac';
import { resetTestDatabase, startTestDatabase, stopTestDatabase } from '../support/test-database';

const userId = '00000000-0000-4000-8000-000000000011';
const otherUserId = '00000000-0000-4000-8000-000000000012';
const token = signToken({ sub: userId, email: 'owner@example.com', role: Role.USER, mfaVerified: true });
const otherToken = signToken({ sub: otherUserId, email: 'other@example.com', role: Role.USER, mfaVerified: true });

async function seedUsers(): Promise<void> {
  const users = AppDataSource.getRepository(UserProfile);
  await users.save([
    { id: userId, email: 'owner@example.com', name: 'Owner' },
    { id: otherUserId, email: 'other@example.com', name: 'Other' },
  ]);
}

describe('financial record API', () => {
  beforeAll(startTestDatabase);
  afterAll(stopTestDatabase);

  beforeEach(async () => {
    await resetTestDatabase();
    await seedUsers();
  });

  it('keeps registration and login from writing any user record', async () => {
    const users = AppDataSource.getRepository(UserProfile);
    const before = await users.count();
    for (const path of ['/api/auth/register', '/api/auth/login']) {
      const response = await request(app).post(path).send({ email: 'new@example.com', name: 'New User' });
      expect(response.status).toBe(410);
      expect(response.body).not.toHaveProperty('token');
    }
    expect(await users.count()).toBe(before);
  });

  it('normalizes a valid asset and protects immutable fields on update', async () => {
    const created = await request(app)
      .post('/api/assets')
      .set('Authorization', `Bearer ${token}`)
      .send({ type: 'cash', value: '1.23000000', currency: 'USD', acquisitionDate: '2025-01-01' });
    expect(created.status).toBe(201);
    expect(created.body.value).toBe('1.23');

    const rejected = await request(app)
      .put(`/api/assets/${created.body.id}`)
      .set('Authorization', `Bearer ${token}`)
      .send({ userId: otherUserId });
    expect(rejected.status).toBe(400);

    const stored = await AppDataSource.getRepository(Asset).findOneByOrFail({ id: created.body.id });
    expect(stored.userId).toBe(userId);
  });

  it('rejects a cross-user update and malformed money without mutating records', async () => {
    const created = await request(app)
      .post('/api/assets')
      .set('Authorization', `Bearer ${token}`)
      .send({ type: 'cash', value: '1', currency: 'USD', acquisitionDate: '2025-01-01' });
    expect(created.status).toBe(201);

    const crossUser = await request(app)
      .put(`/api/assets/${created.body.id}`)
      .set('Authorization', `Bearer ${otherToken}`)
      .send({ value: '2' });
    expect(crossUser.status).toBe(404);

    const invalid = await request(app)
      .post('/api/assets')
      .set('Authorization', `Bearer ${token}`)
      .send({ type: 'cash', value: '-1', currency: 'USD', acquisitionDate: '2025-01-01' });
    expect(invalid.status).toBe(400);
    expect(await AppDataSource.getRepository(Asset).count()).toBe(1);
  });

  it.each([
    ['/api/assets', { type: 'cash', value: '1', currency: 'USD', acquisitionDate: '2025-01-01', id: 'forbidden' }],
    ['/api/liabilities', { type: 'personal_debt', amount: '1', currency: 'USD', userId: otherUserId }],
  ])('rejects protected fields on %s', async (path, body) => {
    const response = await request(app).post(path).set('Authorization', `Bearer ${token}`).send(body);
    expect(response.status).toBe(400);
    expect(await AppDataSource.getRepository(Asset).count()).toBe(0);
    expect(await AppDataSource.getRepository(Liability).count()).toBe(0);
  });

  it('clears a nullable liability due date explicitly', async () => {
    const created = await request(app)
      .post('/api/liabilities')
      .set('Authorization', `Bearer ${token}`)
      .send({ type: 'personal_debt', amount: '10', currency: 'USD', dueDate: '2026-01-01' });
    expect(created.status).toBe(201);

    const updated = await request(app)
      .put(`/api/liabilities/${created.body.id}`)
      .set('Authorization', `Bearer ${token}`)
      .send({ dueDate: null });
    expect(updated.status).toBe(200);

    const stored = await AppDataSource.getRepository(Liability).findOneByOrFail({ id: created.body.id });
    expect(stored.dueDate).toBeNull();
  });

  it('converts an unexpected repository failure into a 500 and remains healthy', async () => {
    const failure = jest.spyOn(AppDataSource, 'getRepository').mockImplementationOnce(() => {
      throw new Error('database unavailable');
    });
    const response = await request(app).get('/api/assets').set('Authorization', `Bearer ${token}`);
    expect(response.status).toBe(500);
    expect(response.body).toEqual({ error: 'Internal server error' });
    failure.mockRestore();

    expect((await request(app).get('/health')).status).toBe(200);
  });
});
