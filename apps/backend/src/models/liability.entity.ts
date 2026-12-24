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

export enum LiabilityType {
  PERSONAL_DEBT = 'personal_debt',
  MORTGAGE = 'mortgage',
  BUSINESS_DEBT = 'business_debt',
  OTHER = 'other',
}

@Entity('liabilities')
export class Liability {
  @PrimaryGeneratedColumn('uuid')
  id!: string;

  @Column()
  userId!: string;

  @ManyToOne(() => UserProfile)
  @JoinColumn({ name: 'userId' })
  user!: UserProfile;

  @Column({ type: 'enum', enum: LiabilityType })
  type!: LiabilityType;

  @Column({ type: 'decimal', precision: 20, scale: 8 })
  amount!: string;

  @Column({ length: 3 })
  currency!: string;

  @Column({ type: 'date', nullable: true })
  dueDate?: Date | null;

  @Column({ nullable: true, type: 'text' })
  notes?: string;

  @CreateDateColumn()
  createdAt!: Date;

  @UpdateDateColumn()
  updatedAt!: Date;
}
