import { Processor, Process, OnQueueFailed } from '@nestjs/bull';
import { Logger } from '@nestjs/common';
import { Job } from 'bull';
import { QUEUE_NAMES, JOB_NAMES } from '../queue.constants';
import { NotificationsService } from '../../notifications/notifications.service';
import { NotificationJobPayload } from '../producers/task-queue.producer';

@Processor(QUEUE_NAMES.NOTIFICATION)
export class NotificationProcessor {
  private readonly logger = new Logger(NotificationProcessor.name);

  constructor(private readonly notificationsService: NotificationsService) {}

  @Process(JOB_NAMES.SEND_NOTIFICATION)
  async handleSendNotification(job: Job<NotificationJobPayload>): Promise<void> {
    const { fcmToken, title, body, data } = job.data;

    await this.notificationsService.sendRaw({ fcmToken, title, body, data });
    this.logger.debug(`Notification delivered to token ...${fcmToken.slice(-6)}`);
  }

  @OnQueueFailed()
  onFailed(job: Job, err: Error): void {
    this.logger.error(
      `Notification job ${job.id} failed after ${job.attemptsMade} attempts: ${err.message}`,
    );
  }
}
