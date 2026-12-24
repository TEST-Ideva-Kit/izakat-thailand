import { mkdtempSync, rmSync, writeFileSync } from 'fs';
import { tmpdir } from 'os';
import { join, resolve } from 'path';
import dotenv from 'dotenv';

it('loads local files before defaults while preserving shell variables', async () => {
  const directory = mkdtempSync(join(tmpdir(), 'izakat-env-'));
  const originalConfig = dotenv.config;
  const applicationRoot = resolve(__dirname, '../..');
  const repositoryRoot = resolve(applicationRoot, '../..');
  const paths = [join(applicationRoot, '.env.local'), join(repositoryRoot, '.env.local'), join(applicationRoot, '.env'), join(repositoryRoot, '.env')];
  const fixturePaths = paths.map((_, index) => join(directory, `${index}.env`));
  writeFileSync(fixturePaths[0], 'FRONTEND_URL=http://backend-local.test\n');
  writeFileSync(fixturePaths[1], 'SUPABASE_URL=https://example.supabase.co\nFRONTEND_URL=http://root-local.test\n');
  writeFileSync(fixturePaths[2], 'PORT=3002\nJWT_SECRET=file-secret\n');
  writeFileSync(fixturePaths[3], 'PORT=3003\n');
  jest.replaceProperty(process, 'env', { NODE_ENV: 'test', JWT_SECRET: 'shell-secret' });
  const config = jest.fn((options?: dotenv.DotenvConfigOptions) => {
    expect(options?.path).toEqual(paths);
    return originalConfig({ ...options, path: fixturePaths });
  });
  jest.doMock('dotenv', () => ({ ...dotenv, config }));
  try {
    await jest.isolateModulesAsync(async () => {
      const { env } = await import('../../src/config/env');
      expect(env.jwt.secret).toBe('shell-secret');
      expect(env.frontendUrl).toBe('http://backend-local.test');
      expect(env.port).toBe(3002);
      expect(process.env.SUPABASE_URL).toBe('https://example.supabase.co');
    });
    expect(config).toHaveBeenCalledTimes(1);
  } finally {
    jest.dontMock('dotenv');
    jest.restoreAllMocks();
    rmSync(directory, { recursive: true, force: true });
  }
});
