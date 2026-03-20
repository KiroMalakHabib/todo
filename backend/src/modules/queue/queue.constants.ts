export const QUEUE_NAMES = {
  PRIORITY: 'priority-queue',
  ARCHIVE: 'archive-queue',
  NOTIFICATION: 'notification-queue',
  MONITORING: 'monitoring-queue',
} as const;

export const JOB_NAMES = {
  ESCALATE_PRIORITY: 'escalate-priority',
  AUTO_ARCHIVE: 'auto-archive',
  SEND_NOTIFICATION: 'send-push-notification',
  CHECK_IN_PROGRESS: 'check-in-progress',
} as const;

/** Shared backoff strategy for all job types */
export const DEFAULT_JOB_OPTIONS = {
  attempts: 3,
  backoff: {
    type: 'exponential' as const,
    delay: 5_000,
  },
  removeOnComplete: 100,
  removeOnFail: 500,
};

export const NOTIFICATION_JOB_OPTIONS = {
  attempts: 5,
  backoff: {
    type: 'exponential' as const,
    delay: 2_000,
  },
  removeOnComplete: 100,
  removeOnFail: 500,
};
