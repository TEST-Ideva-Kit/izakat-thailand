import { Router, Response } from 'express';
import { AppDataSource } from '../config/database';
import { Asset, AssetType, ShafiClassification } from '../models/asset.entity';
import { authenticate, AuthRequest } from '../middleware/auth';
import { requireMfa } from '../middleware/mfa';
import { asyncHandler, AppError } from '../middleware/error-handler';
import {
  optionalBoolean,
  optionalEnum,
  optionalMoney,
  optionalText,
  rejectUnknownKeys,
  requiredDate,
  requiredEnum,
  requireObject,
} from '../middleware/request-validation';

export const assetsRouter = Router();
assetsRouter.use(authenticate, requireMfa);

const assetTypes = Object.values(AssetType);
const classifications = Object.values(ShafiClassification);
const currencies = ['USD', 'THB', 'MYR', 'SGD', 'EUR', 'GBP', 'AED', 'SAR'] as const;
const allowedFields = ['type', 'value', 'currency', 'acquisitionDate', 'quantityGrams', 'shafiClassification', 'isPersonalUse', 'notes'] as const;

function assetValues(body: unknown, creating: boolean) {
  const input = requireObject(body);
  rejectUnknownKeys(input, allowedFields);
  if (creating && (input.type === undefined || input.value === undefined || input.currency === undefined || input.acquisitionDate === undefined)) {
    throw new AppError(400, 'type, value, currency, and acquisitionDate are required');
  }
  return {
    ...(input.type === undefined ? {} : { type: requiredEnum(input.type, assetTypes, 'type') }),
    ...(input.value === undefined ? {} : { value: optionalMoney(input.value, 'value') }),
    ...(input.currency === undefined ? {} : { currency: requiredEnum(input.currency, currencies, 'currency') }),
    ...(input.acquisitionDate === undefined ? {} : { acquisitionDate: requiredDate(input.acquisitionDate, 'acquisitionDate') }),
    ...(input.quantityGrams === undefined ? {} : { quantityGrams: optionalMoney(input.quantityGrams, 'quantityGrams') }),
    ...(input.shafiClassification === undefined ? {} : { shafiClassification: optionalEnum(input.shafiClassification, classifications, 'shafiClassification') }),
    ...(input.isPersonalUse === undefined ? {} : { isPersonalUse: optionalBoolean(input.isPersonalUse, 'isPersonalUse') }),
    ...(input.notes === undefined ? {} : { notes: optionalText(input.notes, 'notes') }),
  };
}

assetsRouter.get('/', asyncHandler(async (req: AuthRequest, res: Response): Promise<void> => {
  const repo = AppDataSource.getRepository(Asset);
  res.json(await repo.find({ where: { userId: req.auth!.sub }, order: { createdAt: 'DESC' } }));
}));

assetsRouter.post('/', asyncHandler(async (req: AuthRequest, res: Response): Promise<void> => {
  const values = assetValues(req.body, true);
  const repo = AppDataSource.getRepository(Asset);
  const asset = repo.create({
    userId: req.auth!.sub,
    ...values,
    hawlStartDate: values.acquisitionDate,
    shafiClassification: values.shafiClassification ?? ShafiClassification.ZAKATABLE,
    isPersonalUse: values.isPersonalUse ?? false,
  });
  res.status(201).json(await repo.save(asset));
}));

assetsRouter.put('/:id', asyncHandler(async (req: AuthRequest, res: Response): Promise<void> => {
  const values = assetValues(req.body, false);
  if (Object.keys(values).length === 0) throw new AppError(400, 'No fields to update');
  const repo = AppDataSource.getRepository(Asset);
  const asset = await repo.findOne({ where: { id: req.params.id, userId: req.auth!.sub } });
  if (!asset) throw new AppError(404, 'Asset not found');
  if (values.acquisitionDate) asset.acquisitionDate = values.acquisitionDate;
  if (values.type) asset.type = values.type;
  if (values.value !== undefined) asset.value = values.value;
  if (values.currency) asset.currency = values.currency;
  if (values.quantityGrams !== undefined) asset.quantityGrams = values.quantityGrams;
  if (values.shafiClassification) asset.shafiClassification = values.shafiClassification;
  if (values.isPersonalUse !== undefined) asset.isPersonalUse = values.isPersonalUse;
  if (values.notes !== undefined) asset.notes = values.notes;
  res.json(await repo.save(asset));
}));

assetsRouter.delete('/:id', asyncHandler(async (req: AuthRequest, res: Response): Promise<void> => {
  const repo = AppDataSource.getRepository(Asset);
  const asset = await repo.findOne({ where: { id: req.params.id, userId: req.auth!.sub } });
  if (!asset) throw new AppError(404, 'Asset not found');
  await repo.remove(asset);
  res.status(204).send();
}));
