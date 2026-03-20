import { Test, TestingModule } from '@nestjs/testing';
import { getRepositoryToken } from '@nestjs/typeorm';
import { PriorityProcessor } from './priority.processor';
import { Task, TaskStatus } from '../../tasks/entities/task.entity';
import { UsersService } from '../../users/users.service';
import { TaskQueueProducer } from '../producers/task-queue.producer';
import { NotificationsService } from '../../notifications/notifications.service';
import { Job } from 'bull';

function makeJob(data: object): Job {
  return { id: 'job-1', name: 'escalate-priority', data, attemptsMade: 0 } as any;
}

describe('PriorityProcessor', () => {
  let processor: PriorityProcessor;
  let taskRepo: any;
  let usersService: any;
  let queueProducer: any;
  let notificationsService: any;

  beforeEach(async () => {
    const module: TestingModule = await Test.createTestingModule({
      providers: [
        PriorityProcessor,
        {
          provide: getRepositoryToken(Task),
          useValue: {
            findOne: jest.fn(),
            update: jest.fn(),
          },
        },
        {
          provide: UsersService,
          useValue: {
            findById: jest.fn(),
            getSettings: jest.fn().mockResolvedValue({ priorityEscalationDays: 2 }),
          },
        },
        {
          provide: TaskQueueProducer,
          useValue: {
            schedulePriorityEscalation: jest.fn().mockResolvedValue(undefined),
          },
        },
        {
          provide: NotificationsService,
          useValue: {
            sendToUser: jest.fn().mockResolvedValue(undefined),
          },
        },
      ],
    }).compile();

    processor = module.get(PriorityProcessor);
    taskRepo = module.get(getRepositoryToken(Task));
    usersService = module.get(UsersService);
    queueProducer = module.get(TaskQueueProducer);
    notificationsService = module.get(NotificationsService);
  });

  afterEach(() => jest.clearAllMocks());

  it('escalates priority and reschedules', async () => {
    const task = {
      id: 'task-1',
      title: 'My Task',
      priority: 5,
      status: TaskStatus.IN_PROGRESS,
      userId: 'user-1',
    };
    taskRepo.findOne.mockResolvedValue(task);
    usersService.findById.mockResolvedValue({ id: 'user-1', fcmToken: 'token-abc' });

    await processor.handleEscalatePriority(
      makeJob({ taskId: 'task-1', userId: 'user-1' }),
    );

    expect(taskRepo.update).toHaveBeenCalledWith('task-1', { priority: 6 });
    expect(notificationsService.sendToUser).toHaveBeenCalled();
    expect(queueProducer.schedulePriorityEscalation).toHaveBeenCalledWith(
      'task-1',
      'user-1',
      2,
    );
  });

  it('caps priority at 10', async () => {
    const task = {
      id: 'task-1',
      title: 'Critical',
      priority: 10,
      status: TaskStatus.TODO,
      userId: 'user-1',
    };
    taskRepo.findOne.mockResolvedValue(task);
    usersService.findById.mockResolvedValue({ id: 'user-1', fcmToken: null });

    await processor.handleEscalatePriority(
      makeJob({ taskId: 'task-1', userId: 'user-1' }),
    );

    // min(10+1, 10) = 10 — no change in update call
    expect(taskRepo.update).toHaveBeenCalledWith('task-1', { priority: 10 });
  });

  it('skips escalation for ARCHIVED tasks', async () => {
    taskRepo.findOne.mockResolvedValue({
      id: 'task-1',
      priority: 3,
      status: TaskStatus.ARCHIVED,
      userId: 'user-1',
    });

    await processor.handleEscalatePriority(
      makeJob({ taskId: 'task-1', userId: 'user-1' }),
    );

    expect(taskRepo.update).not.toHaveBeenCalled();
    expect(notificationsService.sendToUser).not.toHaveBeenCalled();
  });

  it('skips escalation when task not found', async () => {
    taskRepo.findOne.mockResolvedValue(null);

    await processor.handleEscalatePriority(
      makeJob({ taskId: 'nonexistent', userId: 'user-1' }),
    );

    expect(taskRepo.update).not.toHaveBeenCalled();
  });

  it('skips notification when user has no FCM token', async () => {
    taskRepo.findOne.mockResolvedValue({
      id: 'task-1',
      title: 'Task',
      priority: 3,
      status: TaskStatus.TODO,
      userId: 'user-1',
    });
    usersService.findById.mockResolvedValue({ id: 'user-1', fcmToken: null });

    await processor.handleEscalatePriority(
      makeJob({ taskId: 'task-1', userId: 'user-1' }),
    );

    expect(notificationsService.sendToUser).not.toHaveBeenCalled();
  });
});
