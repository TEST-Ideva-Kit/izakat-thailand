import { AppDataSource } from '../config/database';
import { Liability, LiabilityType } from '../models/liability.entity';
import { AppError } from '../middleware/error-handler';

export interface CreateLiabilityDto {
  userId: string;
  type: LiabilityType;
  amount: string;
  currency: string;
  dueDate?: Date | null;
  notes?: string;
}

export type UpdateLiabilityDto = Partial<Omit<CreateLiabilityDto, 'userId'>>;

export class LiabilityService {
  private get repo() {
    return AppDataSource.getRepository(Liability);
  }

  async findAll(userId: string): Promise<Liability[]> {
    return this.repo.find({ where: { userId }, order: { createdAt: 'DESC' } });
  }

  async findById(id: string, userId: string): Promise<Liability> {
    const liability = await this.repo.findOne({ where: { id, userId } });
    if (!liability) throw new AppError(404, 'Liability not found');
    return liability;
  }

  async create(dto: CreateLiabilityDto): Promise<Liability> {
    return this.repo.save(this.repo.create(dto));
  }

  async update(id: string, userId: string, dto: UpdateLiabilityDto): Promise<Liability> {
    const liability = await this.findById(id, userId);
    if (dto.type !== undefined) liability.type = dto.type;
    if (dto.amount !== undefined) liability.amount = dto.amount;
    if (dto.currency !== undefined) liability.currency = dto.currency;
    if (dto.dueDate !== undefined) liability.dueDate = dto.dueDate;
    if (dto.notes !== undefined) liability.notes = dto.notes;
    return this.repo.save(liability);
  }

  async delete(id: string, userId: string): Promise<void> {
    const liability = await this.findById(id, userId);
    await this.repo.remove(liability);
  }


}

export const liabilityService = new LiabilityService();
