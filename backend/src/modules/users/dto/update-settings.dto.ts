import { IsBoolean, IsInt, IsOptional, Min, Max } from 'class-validator';

export class UpdateSettingsDto {
  @IsOptional()
  @IsBoolean()
  notificationsEnabled?: boolean;

  @IsOptional()
  @IsBoolean()
  priorityEscalationEnabled?: boolean;

  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(30)
  priorityEscalationDays?: number;

  @IsOptional()
  @IsBoolean()
  autoArchiveEnabled?: boolean;

  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(90)
  autoArchiveDays?: number;

  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(168) // max 1 week in hours
  monitoringIntervalHours?: number;
}
