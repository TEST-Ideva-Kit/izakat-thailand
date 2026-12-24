import { Request, Response, NextFunction } from 'express';
import speakeasy from 'speakeasy';
import QRCode from 'qrcode';
import { AuthRequest } from './auth';

export function generateMfaSecret(email: string): speakeasy.GeneratedSecret {
  return speakeasy.generateSecret({
    name: `iZakat (${email})`,
    issuer: 'iZakat Thailand',
    length: 32,
  });
}

export function verifyMfaToken(secret: string, token: string): boolean {
  return speakeasy.totp.verify({
    secret,
    encoding: 'base32',
    token,
    window: 1,
  });
}

export async function generateQrCode(otpauthUrl: string): Promise<string> {
  return QRCode.toDataURL(otpauthUrl);
}

export function requireMfa(req: Request, res: Response, next: NextFunction): void {
  if (!(req as AuthRequest).auth?.mfaVerified) {
    res.status(403).json({ error: 'MFA verification required' });
    return;
  }
  next();
}
