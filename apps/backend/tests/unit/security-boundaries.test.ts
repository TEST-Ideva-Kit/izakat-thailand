import request from 'supertest';
import app from '../../src/app';
import { AppDataSource } from '../../src/config/database';
import { signToken } from '../../src/middleware/auth';
import { Role } from '../../src/middleware/rbac';

const pendingMfaToken = signToken({
  sub: '00000000-0000-4000-8000-000000000001',
  email: 'test@example.com',
  role: Role.USER,
  mfaVerified: false,
});

const financialRequests = [
  ['GET', '/api/assets'],
  ['POST', '/api/assets'],
  ['PUT', '/api/assets/not-a-real-id'],
  ['DELETE', '/api/assets/not-a-real-id'],
  ['GET', '/api/liabilities'],
  ['POST', '/api/liabilities'],
  ['PUT', '/api/liabilities/not-a-real-id'],
  ['DELETE', '/api/liabilities/not-a-real-id'],
  ['GET', '/api/calculations'],
  ['POST', '/api/calculations'],
  ['GET', '/api/calculations/not-a-real-id'],
] as const;

function financialRequest(method: string, path: string) {
  return request(app)[method.toLowerCase() as 'get'](path).send({});
}

describe('legacy security boundaries', () => {
  it.each(['/api/auth/login', '/api/auth/register'])('%s never issues a token', async (path) => {
    const response = await request(app).post(path).send({ email: 'known@example.com', name: 'Known User' });
    expect(response.status).toBe(410);
    expect(response.body).not.toHaveProperty('token');
  });

  it.each(financialRequests)('%s %s rejects requests without a token before database access', async (method, path) => {
    const repository = jest.spyOn(AppDataSource, 'getRepository');
    const response = await financialRequest(method, path);
    expect(response.status).toBe(401);
    expect(repository).not.toHaveBeenCalled();
    repository.mockRestore();
  });

  it.each(financialRequests)('%s %s rejects a pre-MFA token before database access', async (method, path) => {
    const repository = jest.spyOn(AppDataSource, 'getRepository');
    const response = await financialRequest(method, path).set('Authorization', `Bearer ${pendingMfaToken}`);
    expect(response.status).toBe(403);
    expect(repository).not.toHaveBeenCalled();
    repository.mockRestore();
  });

  it.each(financialRequests)('%s %s rejects a malformed token before database access', async (method, path) => {
    const repository = jest.spyOn(AppDataSource, 'getRepository');
    const response = await financialRequest(method, path).set('Authorization', 'Bearer not-a-token');
    expect(response.status).toBe(401);
    expect(repository).not.toHaveBeenCalled();
    repository.mockRestore();
  });
});
