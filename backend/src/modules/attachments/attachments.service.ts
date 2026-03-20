import {
  Injectable,
  NotFoundException,
  ForbiddenException,
  BadRequestException,
} from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { Attachment } from './entities/attachment.entity';
import { StorageService } from './storage/storage.service';
import { TasksService } from '../tasks/tasks.service';

const MAX_ATTACHMENTS = 3;
const MAX_FILE_SIZE_BYTES = 5 * 1024 * 1024; // 5 MB

@Injectable()
export class AttachmentsService {
  constructor(
    @InjectRepository(Attachment)
    private readonly attachmentRepo: Repository<Attachment>,
    private readonly storageService: StorageService,
    private readonly tasksService: TasksService,
  ) {}

  async upload(
    userId: string,
    taskId: string,
    file: Express.Multer.File,
  ): Promise<Attachment> {
    // Verify task ownership
    const task = await this.tasksService.findOne(userId, taskId);

    // Validate file size
    if (file.size > MAX_FILE_SIZE_BYTES) {
      throw new BadRequestException(
        `File size ${file.size} exceeds maximum of ${MAX_FILE_SIZE_BYTES} bytes`,
      );
    }

    // Validate attachment count
    const count = await this.attachmentRepo.count({ where: { taskId } });
    if (count >= MAX_ATTACHMENTS) {
      throw new BadRequestException(
        `Task ${taskId} already has the maximum of ${MAX_ATTACHMENTS} attachments`,
      );
    }

    const storageKey = await this.storageService.upload(
      file.buffer,
      file.originalname,
      file.mimetype,
      userId,
    );

    const attachment = this.attachmentRepo.create({
      taskId: task.id,
      userId,
      filename: file.originalname,
      mimetype: file.mimetype,
      sizeBytes: file.size,
      storageKey,
    });

    return this.attachmentRepo.save(attachment);
  }

  async getSignedUrl(
    userId: string,
    taskId: string,
    attachmentId: string,
  ): Promise<{ url: string }> {
    const attachment = await this.findOne(userId, taskId, attachmentId);
    const url = await this.storageService.getSignedUrl(attachment.storageKey);
    return { url };
  }

  async remove(
    userId: string,
    taskId: string,
    attachmentId: string,
  ): Promise<void> {
    const attachment = await this.findOne(userId, taskId, attachmentId);
    await this.storageService.delete(attachment.storageKey);
    await this.attachmentRepo.remove(attachment);
  }

  private async findOne(
    userId: string,
    taskId: string,
    attachmentId: string,
  ): Promise<Attachment> {
    // Ensure task belongs to user
    await this.tasksService.findOne(userId, taskId);

    const attachment = await this.attachmentRepo.findOne({
      where: { id: attachmentId, taskId },
    });
    if (!attachment) throw new NotFoundException(`Attachment ${attachmentId} not found`);
    if (attachment.userId !== userId) throw new ForbiddenException();
    return attachment;
  }
}
