import { Injectable, NotFoundException } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { User } from './entities/user.entity';
import { UserSettings } from './entities/user-settings.entity';
import { UpdateSettingsDto } from './dto/update-settings.dto';

@Injectable()
export class UsersService {
  constructor(
    @InjectRepository(User)
    private readonly userRepo: Repository<User>,
    @InjectRepository(UserSettings)
    private readonly settingsRepo: Repository<UserSettings>,
  ) {}

  async findByFirebaseUid(firebaseUid: string): Promise<User | null> {
    return this.userRepo.findOne({ where: { firebaseUid } });
  }

  async findById(id: string): Promise<User> {
    const user = await this.userRepo.findOne({ where: { id } });
    if (!user) throw new NotFoundException(`User ${id} not found`);
    return user;
  }

  async upsert(data: {
    firebaseUid: string;
    email: string;
    displayName?: string;
  }): Promise<User> {
    let user = await this.findByFirebaseUid(data.firebaseUid);

    if (!user) {
      user = this.userRepo.create(data);
      await this.userRepo.save(user);

      // Create default settings
      const settings = this.settingsRepo.create({ userId: user.id });
      await this.settingsRepo.save(settings);
    } else {
      // Update mutable fields
      user.email = data.email;
      if (data.displayName !== undefined) user.displayName = data.displayName ?? null;
      await this.userRepo.save(user);
    }

    return user;
  }

  async updateFcmToken(userId: string, fcmToken: string): Promise<void> {
    await this.userRepo.update(userId, { fcmToken });
  }

  async getSettings(userId: string): Promise<UserSettings> {
    const settings = await this.settingsRepo.findOne({ where: { userId } });
    if (!settings) throw new NotFoundException('User settings not found');
    return settings;
  }

  async updateSettings(
    userId: string,
    dto: UpdateSettingsDto,
  ): Promise<UserSettings> {
    const settings = await this.getSettings(userId);
    Object.assign(settings, dto);
    return this.settingsRepo.save(settings);
  }

  async deleteUser(userId: string): Promise<void> {
    await this.userRepo.delete(userId);
  }
}
