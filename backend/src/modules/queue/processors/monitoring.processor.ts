import { Processor, Process, OnQueueFailed } from '@nestjs/bull';
import { Logger } from '@nestjs/common';
import { Job } from 'bull';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { QUEUE_NAMES, JOB_NAMES } from '../queue.constants';
import { Task, TaskStatus } from '../../tasks/entities/task.entity';
import { UsersService } from '../../users/users.service';
import { NotificationsService } from '../../notifications/notifications.service';
import { TaskQueueProducer } from '../producers/task-queue.producer';

interface CheckInProgressPayload {
  taskId: string;
  userId: string;
}

@Processor(QUEUE_NAMES.MONITORING)
export class MonitoringProcessor {
  private readonly logger = new Logger(MonitoringProcessor.name);

  constructor(
    @InjectRepository(Task)
    private readonly taskRepo: Repository<Task>,
    private readonly usersService: UsersService,
    private readonly notificationsService: NotificationsService,
    private readonly queueProducer: TaskQueueProducer,
  ) {}

  @Process(JOB_NAMES.CHECK_IN_PROGRESS)
  async handleCheckInProgress(job: Job<CheckInProgressPayload>): Promise<void> {
    const { taskId, userId } = job.data;

    const task = await this.taskRepo.findOne({ where: { id: taskId } });

    if (!task || task.status !== TaskStatus.IN_PROGRESS) {
      // Task is no longer in progress; stop the repeating job
      await this.queueProducer.cancelMonitoring(taskId);
      this.logger.log(`Cancelled monitoring for task ${taskId}: no longer IN_PROGRESS`);
      return;
    }

    const user = await this.usersService.findById(userId);
    if (user.fcmToken) {
      await this.notificationsService.sendToUser(user, {
        title: 'Task Still In Progress',
        body: `"${task.title}" has been in progress for a while. Don't forget to finish it!`,
        data: { taskId, type: 'TASK_IN_PROGRESS_REMINDER' },
      });
    }

    this.logger.log(`Sent in-progress reminder for task ${taskId}`);
  }

  @OnQueueFailed()
  onFailed(job: Job, err: Error): void {
    this.logger.error(
      `Monitoring job ${job.id} failed: ${err.message}`,
      err.stack,
    );
  }
}
