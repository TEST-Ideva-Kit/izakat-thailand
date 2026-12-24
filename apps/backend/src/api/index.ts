import { Router } from 'express';
import { authRouter } from './auth.controller';
import { assetsRouter } from './assets.controller';
import { liabilitiesRouter } from './liabilities.controller';
import { calculationsRouter } from './calculations.controller';

export const apiRouter = Router();

apiRouter.use('/auth', authRouter);
apiRouter.use('/assets', assetsRouter);
apiRouter.use('/liabilities', liabilitiesRouter);
apiRouter.use('/calculations', calculationsRouter);
// apiRouter.use('/payments', paymentsRouter);
