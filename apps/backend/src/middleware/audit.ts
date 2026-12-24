import { Request, Response, NextFunction } from 'express';
import { AuthRequest } from './auth';
import { logger } from '../config/logger';

export function auditLog(req: Request, res: Response, next: NextFunction): void {
  const start = Date.now();
  res.on('finish', () => {
    logger.info('audit', {
      userId: (req as AuthRequest).auth?.sub ?? 'anonymous',
      method: req.method,
      path: req.path,
      statusCode: res.statusCode,
      durationMs: Date.now() - start,
      ip: req.ip,
    });
  });
  next();
}
