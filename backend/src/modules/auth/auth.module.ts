import { Module, OnModuleInit } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import * as admin from 'firebase-admin';
import { AuthController } from './auth.controller';
import { AuthService } from './auth.service';
import { UsersModule } from '../users/users.module';

@Module({
  imports: [UsersModule],
  controllers: [AuthController],
  providers: [AuthService],
  exports: [AuthService],
})
export class AuthModule implements OnModuleInit {
  constructor(private readonly config: ConfigService) {}

  onModuleInit() {
    if (!admin.apps.length) {
      try {
        admin.initializeApp({
          credential: admin.credential.cert({
            projectId: this.config.get<string>('firebase.projectId'),
            clientEmail: this.config.get<string>('firebase.clientEmail'),
            privateKey: this.config.get<string>('firebase.privateKey'),
          }),
        });
      } catch (err) {
        if (this.config.get<string>('app.nodeEnv') === 'development') {
          console.warn('[AuthModule] Firebase init skipped in development:', (err as Error).message);
        } else {
          throw err;
        }
      }
    }
  }
}
