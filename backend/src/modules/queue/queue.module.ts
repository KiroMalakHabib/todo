import { Module } from '@nestjs/common';
import { BullModule } from '@nestjs/bull';
import { TypeOrmModule } from '@nestjs/typeorm';
import { QUEUE_NAMES } from './queue.constants';
import { TaskQueueProducer } from './producers/task-queue.producer';
import { PriorityProcessor } from './processors/priority.processor';
import { ArchiveProcessor } from './processors/archive.processor';
import { MonitoringProcessor } from './processors/monitoring.processor';
import { NotificationProcessor } from './processors/notification.processor';
import { Task } from '../tasks/entities/task.entity';
import { UsersModule } from '../users/users.module';
import { NotificationsModule } from '../notifications/notifications.module';

@Module({
  imports: [
    BullModule.registerQueue(
      { name: QUEUE_NAMES.PRIORITY },
      { name: QUEUE_NAMES.ARCHIVE },
      { name: QUEUE_NAMES.NOTIFICATION },
      { name: QUEUE_NAMES.MONITORING },
    ),
    TypeOrmModule.forFeature([Task]),
    UsersModule,
    NotificationsModule,
  ],
  providers: [
    TaskQueueProducer,
    PriorityProcessor,
    ArchiveProcessor,
    MonitoringProcessor,
    NotificationProcessor,
  ],
  exports: [TaskQueueProducer],
})
export class QueueModule {}
