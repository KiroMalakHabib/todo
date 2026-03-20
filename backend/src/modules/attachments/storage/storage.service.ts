import { Injectable, Logger, OnModuleInit } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import {
  S3Client,
  PutObjectCommand,
  DeleteObjectCommand,
  GetObjectCommand,
  CreateBucketCommand,
  HeadBucketCommand,
} from '@aws-sdk/client-s3';
import { getSignedUrl } from '@aws-sdk/s3-request-presigner';
import { v4 as uuidv4 } from 'uuid';

@Injectable()
export class StorageService implements OnModuleInit {
  private readonly logger = new Logger(StorageService.name);
  private client: S3Client;
  private bucket: string;

  constructor(private readonly config: ConfigService) {}

  async onModuleInit() {
    const endpoint = this.config.get<string>('storage.endpoint');
    this.bucket = this.config.get<string>('storage.bucket', 'task-attachments');

    this.client = new S3Client({
      endpoint,
      region: this.config.get<string>('storage.region', 'us-east-1'),
      credentials: {
        accessKeyId: this.config.get<string>('storage.accessKey', ''),
        secretAccessKey: this.config.get<string>('storage.secretKey', ''),
      },
      forcePathStyle: true, // Required for MinIO
      // Prevent checksum headers that MinIO does not support (responds 400).
      requestChecksumCalculation: 'WHEN_REQUIRED' as any,
      responseChecksumValidation: 'WHEN_REQUIRED' as any,
    });

    this.logger.log(`StorageService initialised — bucket: ${this.bucket}, endpoint: ${endpoint}`);
    await this.ensureBucketExists();
  }

  private async ensureBucketExists(): Promise<void> {
    try {
      await this.client.send(new HeadBucketCommand({ Bucket: this.bucket }));
      this.logger.debug(`Bucket "${this.bucket}" already exists`);
    } catch {
      await this.client.send(new CreateBucketCommand({ Bucket: this.bucket }));
      this.logger.log(`Bucket "${this.bucket}" created`);
    }
  }

  /** Upload a file buffer and return the storage key */
  async upload(
    fileBuffer: Buffer,
    originalName: string,
    mimeType: string,
    userId: string,
  ): Promise<string> {
    const ext = originalName.split('.').pop() ?? 'bin';
    const key = `${userId}/${uuidv4()}.${ext}`;

    await this.client.send(
      new PutObjectCommand({
        Bucket: this.bucket,
        Key: key,
        Body: fileBuffer,
        ContentType: mimeType,
        ContentDisposition: `attachment; filename="${originalName}"`,
      }),
    );

    this.logger.debug(`Uploaded file: ${key}`);
    return key;
  }

  /** Generate a pre-signed GET URL valid for 15 minutes */
  async getSignedUrl(storageKey: string, expiresInSeconds = 900): Promise<string> {
    const command = new GetObjectCommand({ Bucket: this.bucket, Key: storageKey });
    return getSignedUrl(this.client, command, { expiresIn: expiresInSeconds });
  }

  async delete(storageKey: string): Promise<void> {
    await this.client.send(
      new DeleteObjectCommand({ Bucket: this.bucket, Key: storageKey }),
    );
    this.logger.debug(`Deleted file: ${storageKey}`);
  }
}
