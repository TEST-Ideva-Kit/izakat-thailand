import { Router, Response } from 'express';
import { AppDataSource } from '../config/database';
import { Liability, LiabilityType } from '../models/liability.entity';
import { authenticate, AuthRequest } from '../middleware/auth';
import { requireMfa } from '../middleware/mfa';
import { asyncHandler, AppError } from '../middleware/error-handler';
import { optionalDate, optionalMoney, optionalText, rejectUnknownKeys, requiredEnum, requireObject } from '../middleware/request-validation';

export const liabilitiesRouter = Router();
liabilitiesRouter.use(authenticate, requireMfa);

const liabilityTypes = Object.values(LiabilityType);
const currencies = ['USD', 'THB', 'MYR', 'SGD', 'EUR', 'GBP', 'AED', 'SAR'] as const;
const allowedFields = ['type', 'amount', 'currency', 'dueDate', 'notes'] as const;

function liabilityValues(body: unknown, creating: boolean) {
  const input = requireObject(body);
  rejectUnknownKeys(input, allowedFields);
  if (creating && (input.type === undefined || input.amount === undefined || input.currency === undefined)) {
    throw new AppError(400, 'type, amount, and currency are required');
  }
  return {
    ...(input.type === undefined ? {} : { type: requiredEnum(input.type, liabilityTypes, 'type') }),
    ...(input.amount === undefined ? {} : { amount: optionalMoney(input.amount, 'amount') }),
    ...(input.currency === undefined ? {} : { currency: requiredEnum(input.currency, currencies, 'currency') }),
    ...(input.dueDate === undefined ? {} : { dueDate: optionalDate(input.dueDate, 'dueDate') }),
    ...(input.notes === undefined ? {} : { notes: optionalText(input.notes, 'notes') }),
  };
}

liabilitiesRouter.get('/', asyncHandler(async (req: AuthRequest, res: Response): Promise<void> => {
  const repo = AppDataSource.getRepository(Liability);
  res.json(await repo.find({ where: { userId: req.auth!.sub }, order: { createdAt: 'DESC' } }));
}));

liabilitiesRouter.post('/', asyncHandler(async (req: AuthRequest, res: Response): Promise<void> => {
  const values = liabilityValues(req.body, true);
  const repo = AppDataSource.getRepository(Liability);
  res.status(201).json(await repo.save(repo.create({ userId: req.auth!.sub, ...values })));
}));

liabilitiesRouter.put('/:id', asyncHandler(async (req: AuthRequest, res: Response): Promise<void> => {
  const values = liabilityValues(req.body, false);
  if (Object.keys(values).length === 0) throw new AppError(400, 'No fields to update');
  const repo = AppDataSource.getRepository(Liability);
  const liability = await repo.findOne({ where: { id: req.params.id, userId: req.auth!.sub } });
  if (!liability) throw new AppError(404, 'Liability not found');
  if (values.type) liability.type = values.type;
  if (values.amount !== undefined) liability.amount = values.amount;
  if (values.currency) liability.currency = values.currency;
  if ('dueDate' in values) liability.dueDate = values.dueDate;
  if (values.notes !== undefined) liability.notes = values.notes;
  res.json(await repo.save(liability));
}));

liabilitiesRouter.delete('/:id', asyncHandler(async (req: AuthRequest, res: Response): Promise<void> => {
  const repo = AppDataSource.getRepository(Liability);
  const liability = await repo.findOne({ where: { id: req.params.id, userId: req.auth!.sub } });
  if (!liability) throw new AppError(404, 'Liability not found');
  await repo.remove(liability);
  res.status(204).send();
}));
