import { Transform } from 'class-transformer';
import { IsIn, IsOptional, IsString, Length, MaxLength, ValidateIf } from 'class-validator';

const trim = ({ value }: { value: unknown }) => (typeof value === 'string' ? value.trim().replace(/\s+/g, ' ') : value);

export class UpdateMeDto {
  @IsOptional()
  @Transform(trim)
  @IsString()
  @Length(2, 120)
  full_name?: string;

  @IsOptional()
  @IsIn(['ru', 'ky'])
  locale?: 'ru' | 'ky';

  /** file_key из /uploads/presign (purpose=avatar); null — удалить аватар */
  @IsOptional()
  @ValidateIf((_, v) => v !== null)
  @IsString()
  @MaxLength(200)
  avatar_key?: string | null;
}

export class SwitchRoleDto {
  @IsIn(['client', 'driver'])
  active_role: 'client' | 'driver';
}

export class UpdateDeviceDto {
  @IsOptional()
  @IsString()
  @MaxLength(4096)
  fcm_token?: string;

  @IsOptional()
  @IsString()
  @MaxLength(20)
  app_version?: string;
}
