import { Request, Response, NextFunction } from 'express';
import { AuthRequest } from './auth';

export enum Role {
  USER = 'user',
  ADMIN = 'admin',
}

const roleHierarchy: Record<Role, number> = {
  [Role.USER]: 1,
  [Role.ADMIN]: 2,
};

export function requireRole(...roles: Role[]) {
  return (req: Request, res: Response, next: NextFunction): void => {
    const userRole = (req as AuthRequest).auth?.role as Role;
    const hasPermission = roles.some(
      (r) => roleHierarchy[userRole] >= roleHierarchy[r],
    );

    if (!hasPermission) {
      res.status(403).json({ error: 'Insufficient permissions' });
      return;
    }
    next();
  };
}
