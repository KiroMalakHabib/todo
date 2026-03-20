import { Module } from '@nestjs/common';
import { TypeOrmModule } from '@nestjs/typeorm';
import { Attachment } from './entities/attachment.entity';
import { AttachmentsService } from './attachments.service';
import { AttachmentsController } from './attachments.controller';
import { StorageService } from './storage/storage.service';
import { TasksModule } from '../tasks/tasks.module';
import { UsersModule } from '../users/users.module';

@Module({
  imports: [TypeOrmModule.forFeature([Attachment]), TasksModule, UsersModule],
  providers: [AttachmentsService, StorageService],
  controllers: [AttachmentsController],
})
export class AttachmentsModule {}
