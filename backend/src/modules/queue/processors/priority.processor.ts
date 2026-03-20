import { Processor, Process, OnQueueFailed, OnQueueCompleted } from '@nestjs/bull';
import { Logger } from '@nestjs/common';
import { Job } from 'bull';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { QUEUE_NAMES, JOB_NAMES } from '../queue.constants';
import { Task } from '../../tasks/entities/task.entity';
import { UsersService } from '../../users/users.service';
import { TaskQueueProducer } from '../producers/task-queue.producer';
import { NotificationsService } from '../../notifications/notifications.service';

interface EscalatePriorityPayload {
  taskId: string;
  userId: string;
}

@Processor(QUEUE_NAMES.PRIORITY)
export class PriorityProcessor {
  private readonly logger = new Logger(PriorityProcessor.name);

  constructor(
    @InjectRepository(Task)
    private readonly taskRepo: Repository<Task>,
    private readonly usersService: UsersService,
    private readonly queueProducer: TaskQueueProducer,
    private readonly notificationsService: NotificationsService,
  ) {}

  @Process(JOB_NAMES.ESCALATE_PRIORITY)
  async handleEscalatePriority(job: Job<EscalatePriorityPayload>): Promise<void> {
    const { taskId, userId } = job.data;

    const task = await this.taskRepo.findOne({ where: { id: taskId } });
    if (!task || task.status === 'ARCHIVED' || task.status === 'DONE') {
      this.logger.log(`Skipping priority escalation for task ${taskId} (inactive)`);
      return;
    }

    // Escalate: cap at 10
    const newPriority = Math.min(task.priority + 1, 10);
    await this.taskRepo.update(taskId, { priority: newPriority });

    this.logger.log(`Task ${taskId} priority escalated to ${newPriority}`);

    // Send push notification
    const user = await this.usersService.findById(userId);
    if (user.fcmToken) {
      await this.notificationsService.sendToUser(user, {
        title: 'Task Priority Increased',
        body: `"${task.title}" priority has been escalated to ${newPriority}`,
        data: { taskId, type: 'PRIORITY_ESCALATED' },
      });
    }

    // Reschedule next escalation cycle (idempotent)
    const settings = await this.usersService.getSettings(userId);
    await this.queueProducer.schedulePriorityEscalation(
      taskId,
      userId,
      settings.priorityEscalationDays,
    );
  }

  @OnQueueFailed()
  onFailed(job: Job, err: Error): void {
    this.logger.error(
      `Job ${job.id} (${job.name}) failed after ${job.attemptsMade} attempts: ${err.message}`,
      err.stack,
    );
  }

  @OnQueueCompleted()
  onCompleted(job: Job): void {
    this.logger.debug(`Job ${job.id} (${job.name}) completed`);
  }
}
