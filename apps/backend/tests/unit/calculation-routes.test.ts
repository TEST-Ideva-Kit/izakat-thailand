import request from 'supertest';
import app from '../../src/app';
import { AppDataSource } from '../../src/config/database';
import { env } from '../../src/config/env';
import { signToken } from '../../src/middleware/auth';

const token = signToken({ sub: '11111111-1111-4111-8111-111111111111', email: 'synthetic@example.test', role: 'user', mfaVerified: true });
const post = (body: object) => request(app).post('/api/calculations').set('Authorization', `Bearer ${token}`).send(body);
const repo = { find: jest.fn(), create: jest.fn((value) => value), save: jest.fn(async (value) => value) };
const fixture = { nisabPreference: 'gold', currency: 'USD', goldPricePerGram: '60' };

beforeEach(() => {
  jest.clearAllMocks();
  jest.spyOn(AppDataSource, 'getRepository').mockReturnValue(repo as never);
  repo.find.mockResolvedValue([]);
});
afterEach(() => jest.restoreAllMocks());

it.each([undefined, '', '0', '-1', 'NaN', 'Infinity', {}, [], null])('rejects a missing or invalid selected price %p before saving', async (price) => {
  expect((await post({ ...fixture, goldPricePerGram: price })).status).toBe(400);
  expect(repo.save).not.toHaveBeenCalled();
});

it('rejects unsupported output currency before querying', async () => {
  expect((await post({ ...fixture, currency: 'THB' })).status).toBe(400);
  expect(repo.find).not.toHaveBeenCalled();
});

it('rejects non-USD records without calculating a partial result', async () => {
  repo.find.mockResolvedValueOnce([{ id: 'a', currency: 'THB', value: '10000' }]).mockResolvedValueOnce([]);
  expect((await post(fixture)).status).toBe(400);
  expect(repo.save).not.toHaveBeenCalled();
});

it('returns a deliberate 400 for no assets', async () => {
  expect((await post(fixture)).status).toBe(400);
});

it('forwards database rejection to the error handler and stays responsive', async () => {
  repo.find.mockRejectedValueOnce(new Error('private database detail'));
  const response = await post(fixture);
  expect(response.status).toBe(500);
  expect(response.body).toEqual({ error: 'Internal server error' });
  expect((await request(app).get('/health')).status).toBe(200);
});

it('blocks production calculation before database access', async () => {
  jest.replaceProperty(env, 'nodeEnv', 'production');
  expect((await post(fixture)).status).toBe(503);
  expect(repo.find).not.toHaveBeenCalled();
  expect(repo.save).not.toHaveBeenCalled();
});

it('accepts a selected price only and passes database date strings safely', async () => {
  repo.find.mockResolvedValueOnce([{ id: 'a', type: 'cash', currency: 'USD', value: '10000.00000000', acquisitionDate: '2020-01-01', shafiClassification: 'zakatable' }]).mockResolvedValueOnce([]);
  const response = await post(fixture);
  expect(response.status).toBe(201);
  expect(response.body.zakatDue).toBe('250');
  expect(response.body.breakdown).toMatchObject({ provisional: true, policyId: 'provisional-2026.1', currency: 'USD' });
  expect(repo.save).toHaveBeenCalledTimes(1);
});
