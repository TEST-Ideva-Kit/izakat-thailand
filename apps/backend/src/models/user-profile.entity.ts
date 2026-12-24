import {
  Entity,
  PrimaryGeneratedColumn,
  Column,
  CreateDateColumn,
  UpdateDateColumn,
} from 'typeorm';

export enum NisabPreference {
  GOLD = 'gold',
  SILVER = 'silver',
}

export enum HawlMethod {
  LUNAR_CALENDAR = 'lunar_calendar',
  ACQUISITION_DATE = 'acquisition_date',
}

@Entity('user_profiles')
export class UserProfile {
  @PrimaryGeneratedColumn('uuid')
  id!: string;

  @Column({ unique: true })
  email!: string;

  @Column()
  name!: string;

  @Column({ nullable: true })
  preferredCurrency?: string;

  @Column({ nullable: true })
  preferredLocale?: string;

  // Shafi'i jurisprudence settings
  @Column({ type: 'enum', enum: NisabPreference, default: NisabPreference.GOLD })
  nisabPreference!: NisabPreference;

  @Column({ type: 'enum', enum: HawlMethod, default: HawlMethod.LUNAR_CALENDAR })
  hawlMethod!: HawlMethod;

  // MFA
  @Column({ default: false })
  mfaEnabled!: boolean;

  @Column({ nullable: true, select: false })
  mfaSecret?: string;

  @Column({ type: 'varchar', nullable: true })
  oauthProvider?: string;

  @Column({ type: 'varchar', nullable: true })
  oauthId?: string;

  @CreateDateColumn()
  createdAt!: Date;

  @UpdateDateColumn()
  updatedAt!: Date;
}
