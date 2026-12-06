import { Type } from 'class-transformer';
import { IsIn, IsNotEmpty, IsObject, IsOptional, IsString, Matches, MaxLength, ValidateNested } from 'class-validator';

export class RequestOtpDto {
  /** Любой формат КР: "+996 700 123 456", "0700123456" */
  @IsString()
  @MaxLength(24)
  phone: string;

  @IsOptional()
  @IsIn(['whatsapp', 'sms'])
  channel?: 'whatsapp' | 'sms';
}

export class DeviceDto {
  @IsString()
  @Matches(/^[A-Za-z0-9._:-]{8,64}$/)
  device_id: string;

  @IsIn(['android', 'ios'])
  platform: 'android' | 'ios';

  @IsOptional()
  @IsString()
  @MaxLength(20)
  app_version?: string;

  @IsOptional()
  @IsString()
  @MaxLength(4096)
  fcm_token?: string;
}

export class VerifyOtpDto {
  @IsString()
  @MaxLength(24)
  phone: string;

  @Matches(/^\d{6}$/)
  code: string;

  @IsObject()
  @ValidateNested()
  @Type(() => DeviceDto)
  device: DeviceDto;
}

export class RefreshDto {
  @IsString()
  @IsNotEmpty()
  @MaxLength(200)
  refresh_token: string;
}
