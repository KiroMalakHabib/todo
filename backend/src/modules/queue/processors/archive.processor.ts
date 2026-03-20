import { Processor, Process, OnQueueFailed } from '@nestjs/bull';
import { Logger } from '@nestjs/common';
import { Job } from 'bull';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { QUEUE_NAMES, JOB_NAMES } from '../queue.constants';
import { Task, TaskStatus } from '../../tasks/entities/task.entity';
import { UsersService } from '../../users/users.service';
import { NotificationsService } from '../../notifications/notifications.service';

interface AutoArchivePayload {
  taskId: string;
  userId: string;
}

@Processor(QUEUE_NAMES.ARCHIVE)
export class ArchiveProcessor {
  private readonly logger = new Logger(ArchiveProcessor.name);

  constructor(
    @InjectRepository(Task)
    private readonly taskRepo: Repository<Task>,
    private readonly usersService: UsersService,
    private readonly notificationsService: NotificationsService,
  ) {}

  @Process(JOB_NAMES.AUTO_ARCHIVE)
  async handleAutoArchive(job: Job<AutoArchivePayload>): Promise<void> {
    const { taskId, userId } = job.data;

    const task = await this.taskRepo.findOne({ where: { id: taskId } });

    // Guard: only archive if still in DONE state (user may have changed it)
    if (!task || task.status !== TaskStatus.DONE) {
      this.logger.log(`Skipping auto-archive for task ${taskId}: not in DONE state`);
      return;
    }

    await this.taskRepo.update(taskId, {
      status: TaskStatus.ARCHIVED,
      archivedAt: new Date(),
    });

    this.logger.log(`Task ${taskId} auto-archived`);

    const user = await this.usersService.findById(userId);
    if (user.fcmToken) {
      await this.notificationsService.sendToUser(user, {
        title: 'Task Archived',
        body: `"${task.title}" has been automatically archived.`,
        data: { taskId, type: 'TASK_ARCHIVED' },
      });
    }
  }

  @OnQueueFailed()
  onFailed(job: Job, err: Error): void {
    this.logger.error(
      `Archive job ${job.id} failed: ${err.message}`,
      err.stack,
    );
  }
}
