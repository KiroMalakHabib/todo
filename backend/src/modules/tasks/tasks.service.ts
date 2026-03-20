import {
  Injectable,
  NotFoundException,
  BadRequestException,
  ForbiddenException,
} from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { Task, TaskStatus } from './entities/task.entity';
import { CreateTaskDto } from './dto/create-task.dto';
import { UpdateTaskDto } from './dto/update-task.dto';
import { UpdateTaskStatusDto } from './dto/update-task-status.dto';
import { TaskFilterDto } from './dto/task-filter.dto';
import { TaskQueueProducer } from '../queue/producers/task-queue.producer';
import { UsersService } from '../users/users.service';

/** Valid state transitions */
const ALLOWED_TRANSITIONS: Record<TaskStatus, TaskStatus[]> = {
  [TaskStatus.TODO]: [TaskStatus.IN_PROGRESS],
  [TaskStatus.IN_PROGRESS]: [TaskStatus.TODO, TaskStatus.DONE],
  [TaskStatus.DONE]: [TaskStatus.IN_PROGRESS, TaskStatus.ARCHIVED],
  [TaskStatus.ARCHIVED]: [],
};

@Injectable()
export class TasksService {
  constructor(
    @InjectRepository(Task)
    private readonly taskRepo: Repository<Task>,
    private readonly queueProducer: TaskQueueProducer,
    private readonly usersService: UsersService,
  ) {}

  async findAll(userId: string, filter: TaskFilterDto) {
    const { status, priority, page = 1, limit = 20 } = filter;

    const qb = this.taskRepo
      .createQueryBuilder('task')
      .leftJoinAndSelect('task.attachments', 'attachments')
      .where('task.userId = :userId', { userId })
      .orderBy('task.priority', 'DESC')
      .addOrderBy('task.createdAt', 'DESC')
      .skip((page - 1) * limit)
      .take(limit);

    if (status) qb.andWhere('task.status = :status', { status });
    if (priority) qb.andWhere('task.priority = :priority', { priority });

    const [items, total] = await qb.getManyAndCount();
    return { items, total, page, limit };
  }

  async findOne(userId: string, taskId: string): Promise<Task> {
    const task = await this.taskRepo.findOne({
      where: { id: taskId },
      relations: ['attachments'],
    });
    if (!task) throw new NotFoundException(`Task ${taskId} not found`);
    if (task.userId !== userId) throw new ForbiddenException();
    return task;
  }

  async create(userId: string, dto: CreateTaskDto): Promise<Task> {
    const task = this.taskRepo.create({
      ...dto,
      userId,
      dueDate: dto.dueDate ? new Date(dto.dueDate) : null,
      priority: dto.priority ?? 1,
    });
    const saved = await this.taskRepo.save(task);

    // Schedule priority escalation job (only if enabled)
    const settings = await this.usersService.getSettings(userId);
    if (settings.priorityEscalationEnabled) {
      await this.queueProducer.schedulePriorityEscalation(
        saved.id,
        userId,
        settings.priorityEscalationDays,
      );
    }

    return saved;
  }

  async update(userId: string, taskId: string, dto: UpdateTaskDto): Promise<Task> {
    const task = await this.findOne(userId, taskId);
    Object.assign(task, {
      ...dto,
      dueDate: dto.dueDate ? new Date(dto.dueDate) : task.dueDate,
    });
    return this.taskRepo.save(task);
  }

  async updateStatus(
    userId: string,
    taskId: string,
    dto: UpdateTaskStatusDto,
  ): Promise<Task> {
    const task = await this.findOne(userId, taskId);
    const allowed = ALLOWED_TRANSITIONS[task.status];

    if (!allowed.includes(dto.status)) {
      throw new BadRequestException(
        `Cannot transition from ${task.status} to ${dto.status}`,
      );
    }

    const prev = task.status;
    task.status = dto.status;

    if (dto.status === TaskStatus.DONE) {
      task.doneAt = new Date();
    }
    if (dto.status === TaskStatus.ARCHIVED) {
      task.archivedAt = new Date();
    }

    const saved = await this.taskRepo.save(task);

    // Handle side-effects based on new status
    const settings = await this.usersService.getSettings(userId);
    await this.handleStatusSideEffects(saved, prev, settings);

    return saved;
  }

  async remove(userId: string, taskId: string): Promise<void> {
    const task = await this.findOne(userId, taskId);
    await this.taskRepo.remove(task);
  }

  async removeAll(userId: string): Promise<void> {
    await this.taskRepo.delete({ userId });
  }

  private async handleStatusSideEffects(
    task: Task,
    previousStatus: TaskStatus,
    settings: Awaited<ReturnType<UsersService['getSettings']>>,
  ) {
    switch (task.status) {
      case TaskStatus.IN_PROGRESS:
        await this.queueProducer.scheduleMonitoring(
          task.id,
          task.userId,
          settings.monitoringIntervalHours,
        );
        break;
      case TaskStatus.DONE:
        // Cancel monitoring, schedule auto-archive (only if enabled)
        await this.queueProducer.cancelMonitoring(task.id);
        if (settings.autoArchiveEnabled) {
          await this.queueProducer.scheduleAutoArchive(
            task.id,
            task.userId,
            settings.autoArchiveDays,
          );
        }
        break;
      case TaskStatus.ARCHIVED:
        // Cancel any remaining jobs for this task
        await this.queueProducer.cancelAllJobsForTask(task.id);
        break;
      case TaskStatus.TODO:
        if (previousStatus === TaskStatus.IN_PROGRESS) {
          await this.queueProducer.cancelMonitoring(task.id);
        }
        break;
    }
  }
}
