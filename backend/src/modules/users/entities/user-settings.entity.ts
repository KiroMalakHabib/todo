import {
  Entity,
  PrimaryGeneratedColumn,
  Column,
  CreateDateColumn,
  UpdateDateColumn,
  OneToOne,
  JoinColumn,
} from 'typeorm';
import { User } from './user.entity';

@Entity('user_settings')
export class UserSettings {
  @PrimaryGeneratedColumn('uuid')
  id: string;

  @OneToOne(() => User, (user) => user.settings, { onDelete: 'CASCADE' })
  @JoinColumn({ name: 'user_id' })
  user: User;

  @Column({ name: 'user_id' })
  userId: string;

  @Column({ name: 'notifications_enabled', type: 'boolean', default: true })
  notificationsEnabled: boolean;

  @Column({ name: 'priority_escalation_enabled', type: 'boolean', default: true })
  priorityEscalationEnabled: boolean;

  @Column({ name: 'priority_escalation_days', type: 'int', default: 2 })
  priorityEscalationDays: number;

  @Column({ name: 'auto_archive_enabled', type: 'boolean', default: true })
  autoArchiveEnabled: boolean;

  @Column({ name: 'auto_archive_days', type: 'int', default: 7 })
  autoArchiveDays: number;

  @Column({ name: 'monitoring_interval_hours', type: 'int', default: 24 })
  monitoringIntervalHours: number;

  @CreateDateColumn({ name: 'created_at', type: 'timestamptz' })
  createdAt: Date;

  @UpdateDateColumn({ name: 'updated_at', type: 'timestamptz' })
  updatedAt: Date;
}
