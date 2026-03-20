import { Test, TestingModule } from '@nestjs/testing';
import { NotificationsService } from './notifications.service';
import * as admin from 'firebase-admin';
import { User } from '../users/entities/user.entity';

// Mock the firebase-admin messaging module
jest.mock('firebase-admin', () => ({
  messaging: jest.fn().mockReturnValue({
    send: jest.fn(),
  }),
}));

function makeUser(overrides: Partial<User> = {}): User {
  return {
    id: 'user-uuid-1',
    firebaseUid: 'fb-uid-1',
    email: 'test@example.com',
    displayName: 'Test',
    fcmToken: 'valid-fcm-token',
    createdAt: new Date(),
    updatedAt: new Date(),
    tasks: [],
    settings: {} as any,
    ...overrides,
  };
}

describe('NotificationsService', () => {
  let service: NotificationsService;
  let mockSend: jest.Mock;

  beforeEach(async () => {
    const module: TestingModule = await Test.createTestingModule({
      providers: [NotificationsService],
    }).compile();

    service = module.get(NotificationsService);
    mockSend = (admin.messaging() as any).send;
    mockSend.mockResolvedValue('projects/test/messages/msg-id-1');
  });

  afterEach(() => jest.clearAllMocks());

  describe('sendToUser', () => {
    it('sends notification when user has FCM token', async () => {
      const user = makeUser({ fcmToken: 'valid-token' });

      await service.sendToUser(user, { title: 'Hello', body: 'World' });

      expect(mockSend).toHaveBeenCalledWith(
        expect.objectContaining({
          token: 'valid-token',
          notification: { title: 'Hello', body: 'World' },
        }),
      );
    });

    it('skips sending when user has no FCM token', async () => {
      const user = makeUser({ fcmToken: null });

      await service.sendToUser(user, { title: 'Hello', body: 'World' });

      expect(mockSend).not.toHaveBeenCalled();
    });

    it('includes data payload when provided', async () => {
      const user = makeUser();
      const data = { taskId: 'abc', type: 'PRIORITY_ESCALATED' };

      await service.sendToUser(user, { title: 'T', body: 'B', data });

      expect(mockSend).toHaveBeenCalledWith(
        expect.objectContaining({ data }),
      );
    });
  });

  describe('sendRaw', () => {
    it('throws and rethrows on FCM error', async () => {
      mockSend.mockRejectedValue(new Error('FCM error'));

      await expect(
        service.sendRaw({ fcmToken: 'token', title: 'T', body: 'B' }),
      ).rejects.toThrow('FCM error');
    });
  });
});
