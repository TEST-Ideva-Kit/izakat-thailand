import {
  Entity,
  PrimaryGeneratedColumn,
  Column,
  ManyToOne,
  CreateDateColumn,
  UpdateDateColumn,
  JoinColumn,
} from 'typeorm';
import { UserProfile } from './user-profile.entity';

export enum AssetType {
  CASH = 'cash',
  GOLD = 'gold',
  SILVER = 'silver',
  STOCKS = 'stocks',
  BUSINESS = 'business',
  PROPERTY = 'property',
}

// Shafi'i classification determines Zakat applicability rules
export enum ShafiClassification {
  ZAKATABLE = 'zakatable',
  EXEMPT = 'exempt',
  INVESTMENT_PROPERTY = 'investment_property',
  PERSONAL_RESIDENCE = 'personal_residence',
}

@Entity('assets')
export class Asset {
  @PrimaryGeneratedColumn('uuid')
  id!: string;

  @Column()
  userId!: string;

  @ManyToOne(() => UserProfile)
  @JoinColumn({ name: 'userId' })
  user!: UserProfile;

  @Column({ type: 'enum', enum: AssetType })
  type!: AssetType;

  @Column({ type: 'decimal', precision: 20, scale: 8 })
  value!: string;

  @Column({ length: 3 })
  currency!: string;

  // For physical commodities (gold/silver): quantity in grams
  @Column({ type: 'decimal', precision: 20, scale: 8, nullable: true })
  quantityGrams?: string;

  @Column({ type: 'date' })
  acquisitionDate!: Date;

  // Date when Hawl started for this asset (may differ from acquisitionDate)
  @Column({ type: 'date', nullable: true })
  hawlStartDate?: Date;

  @Column({
    type: 'enum',
    enum: ShafiClassification,
    default: ShafiClassification.ZAKATABLE,
  })
  shafiClassification!: ShafiClassification;

  @Column({ default: false })
  isPersonalUse!: boolean;

  @Column({ nullable: true, type: 'text' })
  notes?: string;

  @CreateDateColumn()
  createdAt!: Date;

  @UpdateDateColumn()
  updatedAt!: Date;
}
