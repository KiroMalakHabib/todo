import {
  Controller,
  Post,
  Get,
  Patch,
  Delete,
  Body,
  UseGuards,
  HttpCode,
  HttpStatus,
} from '@nestjs/common';
import { AuthService } from './auth.service';
import { RegisterUserDto } from './dto/register-user.dto';
import { UpdateFcmTokenDto } from './dto/update-fcm-token.dto';
import { FirebaseAuthGuard } from '../../common/guards/firebase-auth.guard';
import { CurrentUser } from '../../common/decorators/current-user.decorator';
import { Public } from '../../common/decorators/public.decorator';
import { User } from '../users/entities/user.entity';
import { UsersService } from '../users/users.service';
import { UpdateSettingsDto } from '../users/dto/update-settings.dto';

@Controller({ path: 'auth', version: '1' })
@UseGuards(FirebaseAuthGuard)
export class AuthController {
  constructor(
    private readonly authService: AuthService,
    private readonly usersService: UsersService,
  ) {}

  /**
   * Called right after Firebase sign-in to upsert the user in our DB.
   * The client sends the decoded Firebase token data in the body.
   */
  @Post('register')
  @Public()
  @HttpCode(HttpStatus.OK)
  register(@Body() dto: RegisterUserDto) {
    return this.authService.register(dto);
  }

  @Get('me')
  getMe(@CurrentUser() user: User) {
    return user;
  }

  @Patch('fcm-token')
  @HttpCode(HttpStatus.NO_CONTENT)
  async updateFcmToken(
    @CurrentUser() user: User,
    @Body() dto: UpdateFcmTokenDto,
  ) {
    await this.usersService.updateFcmToken(user.id, dto.fcmToken);
  }

  @Get('settings')
  getSettings(@CurrentUser() user: User) {
    return this.usersService.getSettings(user.id);
  }

  @Patch('settings')
  updateSettings(@CurrentUser() user: User, @Body() dto: UpdateSettingsDto) {
    return this.usersService.updateSettings(user.id, dto);
  }

  @Delete('me')
  @HttpCode(HttpStatus.NO_CONTENT)
  async deleteMe(@CurrentUser() user: User) {
    await this.authService.deleteAccount(user.id);
  }
}
