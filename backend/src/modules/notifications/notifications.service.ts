import { Injectable, Logger } from '@nestjs/common';
import * as admin from 'firebase-admin';
import { User } from '../users/entities/user.entity';
import { UsersService } from '../users/users.service';

export interface PushPayload {
  title: string;
  body: string;
  data?: Record<string, string>;
}

export interface RawPushPayload extends PushPayload {
  fcmToken: string;
}

@Injectable()
export class NotificationsService {
  private readonly logger = new Logger(NotificationsService.name);

  constructor(private readonly usersService: UsersService) {}

  /**
   * High-level: send to a User entity (checks fcmToken and notificationsEnabled).
   */
  async sendToUser(user: User, payload: PushPayload): Promise<void> {
    if (!user.fcmToken) {
      this.logger.warn(`User ${user.id} has no FCM token; skipping notification`);
      return;
    }
    const settings = await this.usersService.getSettings(user.id);
    if (!settings.notificationsEnabled) {
      this.logger.debug(`Notifications disabled for user ${user.id}; skipping`);
      return;
    }
    await this.sendRaw({ fcmToken: user.fcmToken, ...payload });
  }

  /**
   * Low-level: send to a raw FCM token.
   */
  async sendRaw({ fcmToken, title, body, data }: RawPushPayload): Promise<void> {
    const message: admin.messaging.Message = {
      token: fcmToken,
      notification: { title, body },
      data: data ?? {},
      android: {
        priority: 'high',
        notification: { channelId: 'task_updates', sound: 'default' },
      },
      apns: {
        payload: { aps: { sound: 'default', badge: 1 } },
      },
    };

    try {
      const messageId = await admin.messaging().send(message);
      this.logger.log(`FCM message sent: ${messageId}`);
    } catch (err) {
      // Log and rethrow so BullMQ can retry
      this.logger.error(`FCM send failed: ${(err as Error).message}`, (err as Error).stack);
      throw err;
    }
  }
}
