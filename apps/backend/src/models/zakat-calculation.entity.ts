import {
  Entity,
  PrimaryGeneratedColumn,
  Column,
  ManyToOne,
  CreateDateColumn,
  JoinColumn,
} from 'typeorm';
import { UserProfile } from './user-profile.entity';

export enum CalculationStatus {
  PENDING = 'pending',
  PAID = 'paid',
}

export interface CalculationBreakdown {
  assets: Array<{
    assetId: string;
    type: string;
    valueUSD: string;
    isZakatable: boolean;
    meetsHawl: boolean;
  }>;
  totalAssets: string;
  totalLiabilities: string;
  zakatableWealth: string;
  nisabValueUSD: string;
  meetsNisab: boolean;
  zakatRate: number;
  zakatDue: string;
  currency: string;
  provisional: true;
  policyId: 'provisional-2026.1';
}

@Entity('zakat_calculations')
export class ZakatCalculation {
  @PrimaryGeneratedColumn('uuid')
  id!: string;

  @Column()
  userId!: string;

  @ManyToOne(() => UserProfile)
  @JoinColumn({ name: 'userId' })
  user!: UserProfile;

  @Column({ type: 'decimal', precision: 20, scale: 8 })
  zakatDue!: string;

  @Column({ length: 3, default: 'USD' })
  currency!: string;

  @Column({ type: 'decimal', precision: 20, scale: 8 })
  nisabValueUsed!: string;

  @Column({ type: 'decimal', precision: 20, scale: 8 })
  zakatableWealth!: string;

  @Column({ type: 'jsonb' })
  breakdown!: CalculationBreakdown;

  @Column({ type: 'date' })
  calculationDate!: Date;

  @Column({ type: 'enum', enum: CalculationStatus, default: CalculationStatus.PENDING })
  status!: CalculationStatus;

  @CreateDateColumn()
  createdAt!: Date;
}
