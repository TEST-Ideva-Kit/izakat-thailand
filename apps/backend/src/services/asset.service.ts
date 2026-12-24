import { AppDataSource } from '../config/database';
import { Asset, AssetType, ShafiClassification } from '../models/asset.entity';
import { AppError } from '../middleware/error-handler';

export interface CreateAssetDto {
  userId: string;
  type: AssetType;
  value: string;
  currency: string;
  acquisitionDate: Date;
  quantityGrams?: string;
  shafiClassification?: ShafiClassification;
  isPersonalUse?: boolean;
  notes?: string;
}

export type UpdateAssetDto = Partial<Omit<CreateAssetDto, 'userId'>>;

export class AssetService {
  private get repo() {
    return AppDataSource.getRepository(Asset);
  }

  async findAll(userId: string): Promise<Asset[]> {
    return this.repo.find({ where: { userId }, order: { createdAt: 'DESC' } });
  }

  async findById(id: string, userId: string): Promise<Asset> {
    const asset = await this.repo.findOne({ where: { id, userId } });
    if (!asset) throw new AppError(404, 'Asset not found');
    return asset;
  }

  async create(dto: CreateAssetDto): Promise<Asset> {
    const asset = this.repo.create({
      ...dto,
      shafiClassification: dto.shafiClassification ?? this.inferClassification(dto.type),
      hawlStartDate: dto.acquisitionDate,
    });
    return this.repo.save(asset);
  }

  async update(id: string, userId: string, dto: UpdateAssetDto): Promise<Asset> {
    const asset = await this.findById(id, userId);
    if (dto.type !== undefined) asset.type = dto.type;
    if (dto.value !== undefined) asset.value = dto.value;
    if (dto.currency !== undefined) asset.currency = dto.currency;
    if (dto.acquisitionDate !== undefined) asset.acquisitionDate = dto.acquisitionDate;
    if (dto.quantityGrams !== undefined) asset.quantityGrams = dto.quantityGrams;
    if (dto.shafiClassification !== undefined) asset.shafiClassification = dto.shafiClassification;
    if (dto.isPersonalUse !== undefined) asset.isPersonalUse = dto.isPersonalUse;
    if (dto.notes !== undefined) asset.notes = dto.notes;
    return this.repo.save(asset);
  }

  async delete(id: string, userId: string): Promise<void> {
    const asset = await this.findById(id, userId);
    await this.repo.remove(asset);
  }

  private inferClassification(
    type: AssetType,
  ): ShafiClassification {
    if (type === AssetType.PROPERTY) {
      return ShafiClassification.PERSONAL_RESIDENCE;
    }
    return ShafiClassification.ZAKATABLE;
  }
}

export const assetService = new AssetService();
