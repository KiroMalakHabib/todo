import { Test, TestingModule } from '@nestjs/testing';
import { getRepositoryToken } from '@nestjs/typeorm';
import { BadRequestException, ForbiddenException, NotFoundException } from '@nestjs/common';
import { Repository } from 'typeorm';
import { TasksService } from './tasks.service';
import { Task, TaskStatus } from './entities/task.entity';
import { TaskQueueProducer } from '../queue/producers/task-queue.producer';
import { UsersService } from '../users/users.service';
import { CreateTaskDto } from './dto/create-task.dto';
import { UpdateTaskStatusDto } from './dto/update-task-status.dto';

// ── Helpers ───────────────────────────────────────────────────────────────────

function makeTask(overrides: Partial<Task> = {}): Task {
  return {
    id: 'task-uuid-1',
    userId: 'user-uuid-1',
    title: 'Test task',
    description: null,
    status: TaskStatus.TODO,
    priority: 1,
    dueDate: null,
    doneAt: null,
    archivedAt: null,
    createdAt: new Date(),
    updatedAt: new Date(),
    attachments: [],
    user: {} as any,
    ...overrides,
  };
}

const mockSettings = {
  priorityEscalationDays: 2,
  autoArchiveDays: 7,
  monitoringIntervalHours: 24,
};

// ── Mock factories ─────────────────────────────────────────────────────────────

const mockQb = {
  leftJoinAndSelect: jest.fn().mockReturnThis(),
  where: jest.fn().mockReturnThis(),
  andWhere: jest.fn().mockReturnThis(),
  orderBy: jest.fn().mockReturnThis(),
  addOrderBy: jest.fn().mockReturnThis(),
  skip: jest.fn().mockReturnThis(),
  take: jest.fn().mockReturnThis(),
  getManyAndCount: jest.fn(),
};

const mockTaskRepo = () => ({
  findOne: jest.fn(),
  find: jest.fn(),
  create: jest.fn(),
  save: jest.fn(),
  remove: jest.fn(),
  update: jest.fn(),
  createQueryBuilder: jest.fn().mockReturnValue(mockQb),
});

const mockQueueProducer = () => ({
  schedulePriorityEscalation: jest.fn().mockResolvedValue(undefined),
  scheduleAutoArchive: jest.fn().mockResolvedValue(undefined),
  scheduleMonitoring: jest.fn().mockResolvedValue(undefined),
  cancelMonitoring: jest.fn().mockResolvedValue(undefined),
  cancelAllJobsForTask: jest.fn().mockResolvedValue(undefined),
});

const mockUsersService = () => ({
  getSettings: jest.fn().mockResolvedValue(mockSettings),
  findById: jest.fn(),
});

// ── Tests ──────────────────────────────────────────────────────────────────────

describe('TasksService', () => {
  let service: TasksService;
  let taskRepo: jest.Mocked<Repository<Task>>;
  let queueProducer: jest.Mocked<TaskQueueProducer>;
  let usersService: jest.Mocked<UsersService>;

  beforeEach(async () => {
    const module: TestingModule = await Test.createTestingModule({
      providers: [
        TasksService,
        { provide: getRepositoryToken(Task), useFactory: mockTaskRepo },
        { provide: TaskQueueProducer, useFactory: mockQueueProducer },
        { provide: UsersService, useFactory: mockUsersService },
      ],
    }).compile();

    service = module.get(TasksService);
    taskRepo = module.get(getRepositoryToken(Task));
    queueProducer = module.get(TaskQueueProducer);
    usersService = module.get(UsersService);
  });

  afterEach(() => jest.clearAllMocks());

  // ── findAll ─────────────────────────────────────────────────────────────────

  describe('findAll', () => {
    it('returns paginated tasks for user', async () => {
      const tasks = [makeTask(), makeTask({ id: 'task-uuid-2', title: 'Task 2' })];
      mockQb.getManyAndCount.mockResolvedValue([tasks, 2]);

      const result = await service.findAll('user-uuid-1', { page: 1, limit: 20 });

      expect(result.items).toHaveLength(2);
      expect(result.total).toBe(2);
      expect(result.page).toBe(1);
    });

    it('applies status filter when provided', async () => {
      mockQb.getManyAndCount.mockResolvedValue([[], 0]);

      await service.findAll('user-uuid-1', { status: TaskStatus.IN_PROGRESS, page: 1, limit: 20 });

      expect(mockQb.andWhere).toHaveBeenCalledWith('task.status = :status', {
        status: TaskStatus.IN_PROGRESS,
      });
    });
  });

  // ── findOne ─────────────────────────────────────────────────────────────────

  describe('findOne', () => {
    it('returns task owned by user', async () => {
      const task = makeTask();
      taskRepo.findOne.mockResolvedValue(task);

      const result = await service.findOne('user-uuid-1', 'task-uuid-1');
      expect(result).toEqual(task);
    });

    it('throws NotFoundException when task does not exist', async () => {
      taskRepo.findOne.mockResolvedValue(null);
      await expect(service.findOne('user-uuid-1', 'missing-id')).rejects.toThrow(
        NotFoundException,
      );
    });

    it('throws ForbiddenException when task belongs to another user', async () => {
      taskRepo.findOne.mockResolvedValue(makeTask({ userId: 'other-user' }));
      await expect(service.findOne('user-uuid-1', 'task-uuid-1')).rejects.toThrow(
        ForbiddenException,
      );
    });
  });

  // ── create ──────────────────────────────────────────────────────────────────

  describe('create', () => {
    it('creates a task and schedules priority escalation', async () => {
      const dto: CreateTaskDto = { title: 'New task', priority: 3 };
      const created = makeTask({ title: dto.title, priority: dto.priority });
      taskRepo.create.mockReturnValue(created);
      taskRepo.save.mockResolvedValue(created);

      const result = await service.create('user-uuid-1', dto);

      expect(result).toEqual(created);
      expect(queueProducer.schedulePriorityEscalation).toHaveBeenCalledWith(
        created.id,
        'user-uuid-1',
        mockSettings.priorityEscalationDays,
      );
    });

    it('sets default priority to 1 when not provided', async () => {
      const dto: CreateTaskDto = { title: 'Task without priority' };
      taskRepo.create.mockImplementation((data) => ({ ...makeTask(), ...data } as Task));
      taskRepo.save.mockImplementation(async (t) => t as Task);

      await service.create('user-uuid-1', dto);

      expect(taskRepo.create).toHaveBeenCalledWith(
        expect.objectContaining({ priority: 1 }),
      );
    });
  });

  // ── updateStatus ─────────────────────────────────────────────────────────────

  describe('updateStatus', () => {
    it('transitions TODO → IN_PROGRESS and schedules monitoring', async () => {
      const task = makeTask({ status: TaskStatus.TODO });
      taskRepo.findOne.mockResolvedValue(task);
      taskRepo.save.mockImplementation(async (t) => t as Task);

      const dto: UpdateTaskStatusDto = { status: TaskStatus.IN_PROGRESS };
      const result = await service.updateStatus('user-uuid-1', 'task-uuid-1', dto);

      expect(result.status).toBe(TaskStatus.IN_PROGRESS);
      expect(queueProducer.scheduleMonitoring).toHaveBeenCalledWith(
        'task-uuid-1',
        'user-uuid-1',
        mockSettings.monitoringIntervalHours,
      );
    });

    it('transitions IN_PROGRESS → DONE, sets doneAt, schedules archive, cancels monitoring', async () => {
      const task = makeTask({ status: TaskStatus.IN_PROGRESS });
      taskRepo.findOne.mockResolvedValue(task);
      taskRepo.save.mockImplementation(async (t) => t as Task);

      await service.updateStatus('user-uuid-1', 'task-uuid-1', { status: TaskStatus.DONE });

      expect(taskRepo.save).toHaveBeenCalledWith(
        expect.objectContaining({ status: TaskStatus.DONE, doneAt: expect.any(Date) }),
      );
      expect(queueProducer.cancelMonitoring).toHaveBeenCalledWith('task-uuid-1');
      expect(queueProducer.scheduleAutoArchive).toHaveBeenCalledWith(
        'task-uuid-1',
        'user-uuid-1',
        mockSettings.autoArchiveDays,
      );
    });

    it('transitions DONE → ARCHIVED and cancels all jobs', async () => {
      const task = makeTask({ status: TaskStatus.DONE });
      taskRepo.findOne.mockResolvedValue(task);
      taskRepo.save.mockImplementation(async (t) => t as Task);

      await service.updateStatus('user-uuid-1', 'task-uuid-1', { status: TaskStatus.ARCHIVED });

      expect(queueProducer.cancelAllJobsForTask).toHaveBeenCalledWith('task-uuid-1');
    });

    it('throws BadRequestException for invalid transition TODO → DONE', async () => {
      taskRepo.findOne.mockResolvedValue(makeTask({ status: TaskStatus.TODO }));
      await expect(
        service.updateStatus('user-uuid-1', 'task-uuid-1', { status: TaskStatus.DONE }),
      ).rejects.toThrow(BadRequestException);
    });

    it('throws BadRequestException for invalid transition ARCHIVED → anything', async () => {
      taskRepo.findOne.mockResolvedValue(makeTask({ status: TaskStatus.ARCHIVED }));
      await expect(
        service.updateStatus('user-uuid-1', 'task-uuid-1', { status: TaskStatus.TODO }),
      ).rejects.toThrow(BadRequestException);
    });
  });

  // ── remove ──────────────────────────────────────────────────────────────────

  describe('remove', () => {
    it('removes task owned by user', async () => {
      const task = makeTask();
      taskRepo.findOne.mockResolvedValue(task);
      taskRepo.remove.mockResolvedValue(task);

      await service.remove('user-uuid-1', 'task-uuid-1');
      expect(taskRepo.remove).toHaveBeenCalledWith(task);
    });
  });
});
