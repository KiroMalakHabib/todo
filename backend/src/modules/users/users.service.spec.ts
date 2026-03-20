import { Test, TestingModule } from '@nestjs/testing';
import { getRepositoryToken } from '@nestjs/typeorm';
import { NotFoundException } from '@nestjs/common';
import { UsersService } from './users.service';
import { User } from './entities/user.entity';
import { UserSettings } from './entities/user-settings.entity';

function makeUser(overrides: Partial<User> = {}): User {
  return {
    id: 'user-uuid-1',
    firebaseUid: 'firebase-uid-1',
    email: 'test@example.com',
    displayName: 'Test User',
    fcmToken: null,
    createdAt: new Date(),
    updatedAt: new Date(),
    tasks: [],
    settings: {} as any,
    ...overrides,
  };
}

function makeSettings(overrides: Partial<UserSettings> = {}): UserSettings {
  return {
    id: 'settings-uuid-1',
    userId: 'user-uuid-1',
    priorityEscalationDays: 2,
    autoArchiveDays: 7,
    monitoringIntervalHours: 24,
    createdAt: new Date(),
    updatedAt: new Date(),
    user: {} as any,
    ...overrides,
  };
}

describe('UsersService', () => {
  let service: UsersService;
  let userRepo: any;
  let settingsRepo: any;

  beforeEach(async () => {
    const module: TestingModule = await Test.createTestingModule({
      providers: [
        UsersService,
        {
          provide: getRepositoryToken(User),
          useValue: {
            findOne: jest.fn(),
            create: jest.fn(),
            save: jest.fn(),
            update: jest.fn(),
          },
        },
        {
          provide: getRepositoryToken(UserSettings),
          useValue: {
            findOne: jest.fn(),
            create: jest.fn(),
            save: jest.fn(),
          },
        },
      ],
    }).compile();

    service = module.get(UsersService);
    userRepo = module.get(getRepositoryToken(User));
    settingsRepo = module.get(getRepositoryToken(UserSettings));
  });

  afterEach(() => jest.clearAllMocks());

  describe('findByFirebaseUid', () => {
    it('returns user when found', async () => {
      const user = makeUser();
      userRepo.findOne.mockResolvedValue(user);
      expect(await service.findByFirebaseUid('firebase-uid-1')).toEqual(user);
    });

    it('returns null when not found', async () => {
      userRepo.findOne.mockResolvedValue(null);
      expect(await service.findByFirebaseUid('nonexistent')).toBeNull();
    });
  });

  describe('findById', () => {
    it('throws NotFoundException for unknown id', async () => {
      userRepo.findOne.mockResolvedValue(null);
      await expect(service.findById('unknown-id')).rejects.toThrow(NotFoundException);
    });
  });

  describe('upsert', () => {
    it('creates new user with default settings when not found', async () => {
      userRepo.findOne.mockResolvedValue(null);
      const newUser = makeUser();
      userRepo.create.mockReturnValue(newUser);
      userRepo.save.mockResolvedValue(newUser);
      settingsRepo.create.mockReturnValue(makeSettings());
      settingsRepo.save.mockResolvedValue(makeSettings());

      const result = await service.upsert({
        firebaseUid: 'firebase-uid-1',
        email: 'test@example.com',
        displayName: 'Test User',
      });

      expect(result).toEqual(newUser);
      expect(settingsRepo.create).toHaveBeenCalledWith({ userId: newUser.id });
      expect(settingsRepo.save).toHaveBeenCalledTimes(1);
    });

    it('updates existing user without creating settings again', async () => {
      const existing = makeUser();
      userRepo.findOne.mockResolvedValue(existing);
      userRepo.save.mockResolvedValue(existing);

      await service.upsert({
        firebaseUid: 'firebase-uid-1',
        email: 'new@example.com',
      });

      expect(userRepo.save).toHaveBeenCalledTimes(1);
      expect(settingsRepo.save).not.toHaveBeenCalled();
    });
  });

  describe('updateFcmToken', () => {
    it('updates fcm token', async () => {
      userRepo.update.mockResolvedValue({});
      await service.updateFcmToken('user-uuid-1', 'new-fcm-token');
      expect(userRepo.update).toHaveBeenCalledWith('user-uuid-1', { fcmToken: 'new-fcm-token' });
    });
  });

  describe('updateSettings', () => {
    it('updates settings fields', async () => {
      const settings = makeSettings();
      settingsRepo.findOne.mockResolvedValue(settings);
      settingsRepo.save.mockImplementation(async (s: unknown) => s);

      const result = await service.updateSettings('user-uuid-1', {
        autoArchiveDays: 14,
        priorityEscalationDays: 3,
      });

      expect(result.autoArchiveDays).toBe(14);
      expect(result.priorityEscalationDays).toBe(3);
    });

    it('throws NotFoundException when settings not found', async () => {
      settingsRepo.findOne.mockResolvedValue(null);
      await expect(service.updateSettings('user-uuid-1', {})).rejects.toThrow(NotFoundException);
    });
  });
});
