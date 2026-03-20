import { Test, TestingModule } from '@nestjs/testing';
import { getRepositoryToken } from '@nestjs/typeorm';
import { BadRequestException, NotFoundException } from '@nestjs/common';
import { AttachmentsService } from './attachments.service';
import { Attachment } from './entities/attachment.entity';
import { StorageService } from './storage/storage.service';
import { TasksService } from '../tasks/tasks.service';
import { TaskStatus } from '../tasks/entities/task.entity';

function makeAttachment(overrides: Partial<Attachment> = {}): Attachment {
  return {
    id: 'att-uuid-1',
    taskId: 'task-uuid-1',
    userId: 'user-uuid-1',
    filename: 'test.pdf',
    mimetype: 'application/pdf',
    sizeBytes: 1024,
    storageKey: 'user-uuid-1/test.pdf',
    createdAt: new Date(),
    task: {} as any,
    user: {} as any,
    ...overrides,
  };
}

function makeFile(overrides: Partial<Express.Multer.File> = {}): Express.Multer.File {
  return {
    fieldname: 'file',
    originalname: 'document.pdf',
    encoding: '7bit',
    mimetype: 'application/pdf',
    size: 1024,
    buffer: Buffer.from('fake-content'),
    destination: '',
    filename: '',
    path: '',
    stream: null as any,
    ...overrides,
  };
}

describe('AttachmentsService', () => {
  let service: AttachmentsService;
  let attachmentRepo: any;
  let storageService: any;
  let tasksService: any;

  beforeEach(async () => {
    const module: TestingModule = await Test.createTestingModule({
      providers: [
        AttachmentsService,
        {
          provide: getRepositoryToken(Attachment),
          useValue: {
            count: jest.fn(),
            create: jest.fn(),
            save: jest.fn(),
            findOne: jest.fn(),
            remove: jest.fn(),
          },
        },
        {
          provide: StorageService,
          useValue: {
            upload: jest.fn().mockResolvedValue('user-uuid-1/uploaded.pdf'),
            getSignedUrl: jest.fn().mockResolvedValue('https://signed.url/file.pdf'),
            delete: jest.fn().mockResolvedValue(undefined),
          },
        },
        {
          provide: TasksService,
          useValue: {
            findOne: jest.fn().mockResolvedValue({
              id: 'task-uuid-1',
              userId: 'user-uuid-1',
              status: TaskStatus.IN_PROGRESS,
            }),
          },
        },
      ],
    }).compile();

    service = module.get(AttachmentsService);
    attachmentRepo = module.get(getRepositoryToken(Attachment));
    storageService = module.get(StorageService);
    tasksService = module.get(TasksService);
  });

  afterEach(() => jest.clearAllMocks());

  describe('upload', () => {
    it('uploads file and persists attachment record', async () => {
      attachmentRepo.count.mockResolvedValue(0);
      const att = makeAttachment();
      attachmentRepo.create.mockReturnValue(att);
      attachmentRepo.save.mockResolvedValue(att);

      const result = await service.upload('user-uuid-1', 'task-uuid-1', makeFile());

      expect(storageService.upload).toHaveBeenCalledWith(
        expect.any(Buffer),
        'document.pdf',
        'application/pdf',
        'user-uuid-1',
      );
      expect(attachmentRepo.save).toHaveBeenCalledTimes(1);
      expect(result).toEqual(att);
    });

    it('rejects file exceeding 5 MB', async () => {
      attachmentRepo.count.mockResolvedValue(0);
      const bigFile = makeFile({ size: 6 * 1024 * 1024 });

      await expect(
        service.upload('user-uuid-1', 'task-uuid-1', bigFile),
      ).rejects.toThrow(BadRequestException);

      expect(storageService.upload).not.toHaveBeenCalled();
    });

    it('rejects upload when task already has 3 attachments', async () => {
      attachmentRepo.count.mockResolvedValue(3);

      await expect(
        service.upload('user-uuid-1', 'task-uuid-1', makeFile()),
      ).rejects.toThrow(BadRequestException);
    });
  });

  describe('getSignedUrl', () => {
    it('returns a signed URL for the attachment', async () => {
      attachmentRepo.findOne.mockResolvedValue(makeAttachment());

      const result = await service.getSignedUrl('user-uuid-1', 'task-uuid-1', 'att-uuid-1');
      expect(result.url).toBe('https://signed.url/file.pdf');
    });

    it('throws NotFoundException when attachment not found', async () => {
      attachmentRepo.findOne.mockResolvedValue(null);

      await expect(
        service.getSignedUrl('user-uuid-1', 'task-uuid-1', 'missing-id'),
      ).rejects.toThrow(NotFoundException);
    });
  });

  describe('remove', () => {
    it('deletes from storage and removes record', async () => {
      const att = makeAttachment();
      attachmentRepo.findOne.mockResolvedValue(att);
      attachmentRepo.remove.mockResolvedValue(att);

      await service.remove('user-uuid-1', 'task-uuid-1', 'att-uuid-1');

      expect(storageService.delete).toHaveBeenCalledWith(att.storageKey);
      expect(attachmentRepo.remove).toHaveBeenCalledWith(att);
    });
  });
});
