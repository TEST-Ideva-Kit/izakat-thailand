import { Router, Response } from 'express';
import { AppDataSource } from '../config/database';
import { UserProfile } from '../models/user-profile.entity';
import { signToken, authenticate, AuthRequest } from '../middleware/auth';
import { generateMfaSecret, generateQrCode, verifyMfaToken, requireMfa } from '../middleware/mfa';
import { Role } from '../middleware/rbac';
import { asyncHandler, AppError } from '../middleware/error-handler';

export const authRouter = Router();
const repo = () => AppDataSource.getRepository(UserProfile);

authRouter.post('/register', (_req, res): void => {
  res.status(410).json({ error: 'Registration is unavailable until secure account provisioning is implemented' });
});

authRouter.post('/login', (_req, res): void => {
  res.status(410).json({ error: 'Login is unavailable until secure credential verification is implemented' });
});

authRouter.post('/mfa/enrol', authenticate, asyncHandler(async (req: AuthRequest, res: Response): Promise<void> => {
  const user = await repo().findOne({ where: { id: req.auth!.sub }, select: ['id', 'email', 'mfaSecret', 'mfaEnabled'] });
  if (!user) throw new AppError(404, 'User not found');
  if (user.mfaEnabled) throw new AppError(409, 'MFA already enabled');

  const secret = generateMfaSecret(user.email);
  user.mfaSecret = secret.base32;
  await repo().save(user);

  const qrCode = await generateQrCode(secret.otpauth_url!);
  res.json({ secret: secret.base32, qrCode });
}));

authRouter.post('/mfa/verify', authenticate, asyncHandler(async (req: AuthRequest, res: Response): Promise<void> => {
  const { token } = req.body as { token: string };
  const user = await repo().findOne({ where: { id: req.auth!.sub }, select: ['id', 'email', 'mfaSecret', 'mfaEnabled'] });
  if (!user?.mfaSecret) throw new AppError(400, 'MFA not enrolled');

  const valid = verifyMfaToken(user.mfaSecret, token);
  if (!valid) throw new AppError(401, 'Invalid MFA token');

  if (!user.mfaEnabled) {
    user.mfaEnabled = true;
    await repo().save(user);
  }

  const newToken = signToken({ sub: user.id, email: user.email, role: Role.USER, mfaVerified: true });
  res.json({ token: newToken });
}));

authRouter.get('/me', authenticate, requireMfa, asyncHandler(async (req: AuthRequest, res: Response): Promise<void> => {
  const user = await repo().findOne({ where: { id: req.auth!.sub } });
  if (!user) throw new AppError(404, 'User not found');
  res.json(user);
}));
