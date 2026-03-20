import { Injectable } from '@nestjs/common';
import { UsersService } from '../users/users.service';
import { RegisterUserDto } from './dto/register-user.dto';
import { User } from '../users/entities/user.entity';

@Injectable()
export class AuthService {
  constructor(private readonly usersService: UsersService) {}

  async register(dto: RegisterUserDto): Promise<User> {
    return this.usersService.upsert({
      firebaseUid: dto.firebaseUid,
      email: dto.email,
      displayName: dto.displayName,
    });
  }

  async deleteAccount(userId: string): Promise<void> {
    await this.usersService.deleteUser(userId);
  }
}
