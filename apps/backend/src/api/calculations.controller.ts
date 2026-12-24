import { Router, Response } from 'express';
import { AppDataSource } from '../config/database';
import { env } from '../config/env';
import { Asset, ShafiClassification } from '../models/asset.entity';
import { Liability } from '../models/liability.entity';
import { ZakatCalculation, CalculationStatus } from '../models/zakat-calculation.entity';
import { ZakatCalculationService, AssetInput } from '../services/zakat-calculation.service';
import { NisabService } from '../services/nisab.service';
import { HawlService } from '../services/hawl.service';
import { authenticate, AuthRequest } from '../middleware/auth';
import { requireMfa } from '../middleware/mfa';
import { AppError, asyncHandler } from '../middleware/error-handler';
import { rejectUnknownKeys, requireObject, requiredEnum, requiredMoney } from '../middleware/request-validation';

export const calculationsRouter = Router();
calculationsRouter.use(authenticate, requireMfa);

calculationsRouter.post('/', asyncHandler(async (req: AuthRequest, res: Response): Promise<void> => {
  if (env.nodeEnv === 'production') {
    throw new AppError(503, 'Legacy calculation is unavailable: no approved production policy');
  }
  const body = requireObject(req.body);
  rejectUnknownKeys(body, ['nisabPreference', 'currency', 'goldPricePerGram', 'silverPricePerGram']);
  const nisabPreference = requiredEnum(body.nisabPreference ?? 'gold', ['gold', 'silver'], 'nisabPreference');
  const currency = requiredEnum(body.currency ?? 'USD', ['USD'], 'currency: prototype supports USD only');
  const price = requiredMoney(body[`${nisabPreference}PricePerGram`], `${nisabPreference}PricePerGram`);
  const nisabService = new NisabService(nisabPreference === 'gold' ? price : undefined, nisabPreference === 'silver' ? price : undefined);
  try {
    nisabService.getNisabThresholdUSD(nisabPreference);
  } catch {
    throw new AppError(400, 'A positive, supported price is required for the selected standard');
  }

  const userId = req.auth!.sub;
  const assetRepo = AppDataSource.getRepository(Asset);
  const liabilityRepo = AppDataSource.getRepository(Liability);
  const calcRepo = AppDataSource.getRepository(ZakatCalculation);
  const assets = await assetRepo.find({ where: { userId } });
  const liabilities = await liabilityRepo.find({ where: { userId } });
  if (assets.length === 0) throw new AppError(400, 'No assets found. Add assets before calculating Zakat.');
  if ([...assets, ...liabilities].some((record) => record.currency !== 'USD')) {
    throw new AppError(400, 'Prototype calculation supports USD records only; no conversion rate is available');
  }
  if (liabilities.length > 0) throw new AppError(400, 'Liability deductions require an approved policy');

  const hawlService = new HawlService();
  const today = new Date();
  const assetInputs: AssetInput[] = assets.map((asset) => {
    const start = new Date(asset.hawlStartDate ?? asset.acquisitionDate);
    if (Number.isNaN(start.getTime()) || start > today) {
      throw new AppError(400, 'Asset chronology needs review');
    }
    return {
      id: asset.id,
      type: asset.type,
      valueUSD: asset.value,
      shafiClassification: asset.shafiClassification ?? ShafiClassification.ZAKATABLE,
      hawlDaysElapsed: hawlService.checkHawl(start, today).daysElapsed,
      isPersonalUse: asset.isPersonalUse,
    };
  });
  let result;
  try {
    result = new ZakatCalculationService(nisabService, hawlService).calculate({ assets: assetInputs, liabilities: [], nisabPreference, currency });
  } catch (error) {
    if (error instanceof TypeError || error instanceof RangeError) throw new AppError(400, 'Calculation inputs need review');
    throw error;
  }

  const calculation = calcRepo.create({
    userId,
    zakatDue: result.zakatDue,
    currency,
    nisabValueUsed: result.breakdown.nisabValueUSD,
    zakatableWealth: result.breakdown.zakatableWealth,
    breakdown: result.breakdown,
    calculationDate: today,
    status: CalculationStatus.PENDING,
  });
  res.status(201).json(await calcRepo.save(calculation));
}));

calculationsRouter.get('/', asyncHandler(async (req: AuthRequest, res: Response): Promise<void> => {
  const repo = AppDataSource.getRepository(ZakatCalculation);
  res.json(await repo.find({ where: { userId: req.auth!.sub }, order: { createdAt: 'DESC' } }));
}));

calculationsRouter.get('/:id', asyncHandler(async (req: AuthRequest, res: Response): Promise<void> => {
  const repo = AppDataSource.getRepository(ZakatCalculation);
  const calc = await repo.findOne({ where: { id: req.params.id, userId: req.auth!.sub } });
  if (!calc) throw new AppError(404, 'Calculation not found');
  res.json(calc);
}));
