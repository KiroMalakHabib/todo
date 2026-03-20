import { IsEmail, IsNotEmpty, IsOptional, IsString, Length } from 'class-validator';

export class RegisterUserDto {
  @IsString()
  @IsNotEmpty()
  @Length(1, 128)
  firebaseUid: string;

  @IsEmail()
  email: string;

  @IsOptional()
  @IsString()
  @Length(1, 255)
  displayName?: string;
}
