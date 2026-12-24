import 'reflect-metadata';
import express from 'express';
import helmet from 'helmet';
import cors from 'cors';
import rateLimit from 'express-rate-limit';
import { env } from './config/env';
import { apiRouter } from './api/index';
import { errorHandler, notFoundHandler } from './middleware/error-handler';
import { auditLog } from './middleware/audit';

export function createApp() {
  const app = express();
  app.use(helmet());
  app.use(cors({ origin: env.frontendUrl, credentials: true }));
  app.use(express.json({ limit: '1mb' }));
  app.use(rateLimit({ windowMs: 15 * 60 * 1000, max: 200, standardHeaders: true }));
  app.use(auditLog);
  app.get('/health', (_req, res) => res.json({ status: 'ok', service: 'izakat-backend' }));
  app.use('/api', apiRouter);
  app.use(notFoundHandler);
  app.use(errorHandler);
  return app;
}

export default createApp();
