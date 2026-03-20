import { Injectable, Logger } from '@nestjs/common';
import { InjectQueue } from '@nestjs/bull';
import { Queue, JobId } from 'bull';
import {
  QUEUE_NAMES,
  JOB_NAMES,
  DEFAULT_JOB_OPTIONS,
  NOTIFICATION_JOB_OPTIONS,
} from '../queue.constants';

export interface NotificationJobPayload {
  userId: string;
  fcmToken: string;
  title: string;
  body: string;
  data?: Record<string, string>;
}

@Injectable()
export class TaskQueueProducer {
  private readonly logger = new Logger(TaskQueueProducer.name);

  constructor(
    @InjectQueue(QUEUE_NAMES.PRIORITY)
    private readonly priorityQueue: Queue,

    @InjectQueue(QUEUE_NAMES.ARCHIVE)
    private readonly archiveQueue: Queue,

    @InjectQueue(QUEUE_NAMES.NOTIFICATION)
    private readonly notificationQueue: Queue,

    @InjectQueue(QUEUE_NAMES.MONITORING)
    private readonly monitoringQueue: Queue,
  ) {}

  // ── Priority escalation ──────────────────────────────────────────────────

  async schedulePriorityEscalation(
    taskId: string,
    userId: string,
    intervalDays: number,
  ): Promise<void> {
    const jobId: JobId = `priority:${taskId}`;
    const delayMs = intervalDays * 24 * 60 * 60 * 1000;

    // Remove existing job first (idempotent rescheduling)
    const existing = await this.priorityQueue.getJob(jobId);
    if (existing) await existing.remove();

    await this.priorityQueue.add(
      JOB_NAMES.ESCALATE_PRIORITY,
      { taskId, userId },
      { ...DEFAULT_JOB_OPTIONS, jobId, delay: delayMs },
    );

    this.logger.log(`Scheduled priority escalation for task ${taskId} in ${intervalDays}d`);
  }

  // ── Auto archive ─────────────────────────────────────────────────────────

  async scheduleAutoArchive(
    taskId: string,
    userId: string,
    delayDays: number,
  ): Promise<void> {
    const jobId: JobId = `archive:${taskId}`;
    const delayMs = delayDays * 24 * 60 * 60 * 1000;

    const existing = await this.archiveQueue.getJob(jobId);
    if (existing) await existing.remove();

    await this.archiveQueue.add(
      JOB_NAMES.AUTO_ARCHIVE,
      { taskId, userId },
      { ...DEFAULT_JOB_OPTIONS, jobId, delay: delayMs },
    );

    this.logger.log(`Scheduled auto-archive for task ${taskId} in ${delayDays}d`);
  }

  // ── Monitoring ───────────────────────────────────────────────────────────

  async scheduleMonitoring(
    taskId: string,
    userId: string,
    intervalHours: number,
  ): Promise<void> {
    const repeatJobKey = `monitoring:${taskId}`;
    const repeatMs = intervalHours * 60 * 60 * 1000;

    await this.monitoringQueue.add(
      JOB_NAMES.CHECK_IN_PROGRESS,
      { taskId, userId },
      {
        ...DEFAULT_JOB_OPTIONS,
        repeat: { every: repeatMs, key: repeatJobKey },
        jobId: `monitoring:${taskId}:first`,
        delay: repeatMs,
      },
    );

    this.logger.log(`Scheduled monitoring for task ${taskId} every ${intervalHours}h`);
  }

  async cancelMonitoring(taskId: string): Promise<void> {
    const repeatableJobs = await this.monitoringQueue.getRepeatableJobs();
    const job = repeatableJobs.find((j) => j.key === `monitoring:${taskId}`);
    if (job) {
      await this.monitoringQueue.removeRepeatableByKey(job.key);
      this.logger.log(`Cancelled monitoring for task ${taskId}`);
    }
  }

  async cancelAllJobsForTask(taskId: string): Promise<void> {
    await Promise.allSettled([
      this.cancelMonitoring(taskId),
      this.archiveQueue.getJob(`archive:${taskId}`).then((j) => j?.remove()),
      this.priorityQueue.getJob(`priority:${taskId}`).then((j) => j?.remove()),
    ]);
    this.logger.log(`Cancelled all jobs for task ${taskId}`);
  }

  // ── Notifications ────────────────────────────────────────────────────────

  async enqueueNotification(payload: NotificationJobPayload): Promise<void> {
    await this.notificationQueue.add(
      JOB_NAMES.SEND_NOTIFICATION,
      payload,
      NOTIFICATION_JOB_OPTIONS,
    );
  }
}
