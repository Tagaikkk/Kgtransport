import { Transform, Type } from 'class-transformer';
import { IsBoolean, IsDateString, IsIn, IsInt, IsNumber, IsOptional, IsString, Length, Max, MaxLength, Min, ValidateNested } from 'class-validator';
import { LatLngDto } from '../../../shared/geo/geo';
import { SEARCH_MAX_KM } from '../domain/equipment';

const trim = ({ value }: { value: unknown }) => (typeof value === 'string' ? value.trim() : value);
const bool = ({ value }: { value: unknown }) => value === true || value === 'true';

export class BaseDto extends LatLngDto {
  @IsOptional() @Transform(trim) @IsString() @MaxLength(255)
  address?: string;
}

export class SaveListingDto {
  @ValidateNested() @Type(() => BaseDto)
  base: BaseDto;

  @IsInt() @Min(1) @Max(500)
  service_radius_km: number;

  @IsOptional() @IsInt() @Min(100)
  price_per_hour?: number;

  @IsOptional() @IsInt() @Min(100)
  price_per_shift?: number;

  @IsOptional() @IsInt() @Min(1) @Max(24)
  min_hours?: number;

  @IsOptional() @IsBoolean()
  with_operator?: boolean;

  @IsOptional() @Transform(trim) @IsString() @MaxLength(1000)
  description?: string;

  @IsBoolean()
  is_published: boolean;
}

export class SetStatusDto {
  @IsIn(['free', 'busy', 'offline'])
  status: 'free' | 'busy' | 'offline';
}

export class SearchListingsDto extends LatLngDto {
  @IsOptional() @Type(() => Number) @IsInt() @Min(1) @Max(SEARCH_MAX_KM)
  radius_km?: number;

  @IsOptional() @IsString() @MaxLength(32)
  category?: string;

  /** Грузоподъёмность стрелы, т */
  @IsOptional() @Type(() => Number) @IsNumber() @Min(0)
  min_lift_t?: number;

  /** Вылет стрелы, м */
  @IsOptional() @Type(() => Number) @IsNumber() @Min(0)
  min_boom_m?: number;

  /** Объём ковша, м³ */
  @IsOptional() @Type(() => Number) @IsNumber() @Min(0)
  min_bucket_m3?: number;

  @IsOptional() @Type(() => Number) @IsInt() @Min(0)
  min_payload_kg?: number;

  /** Только «Свободен» */
  @IsOptional() @Transform(bool)
  only_free?: boolean;

  /** Только те, кто подаёт технику в эту точку (радиус подачи владельца) */
  @IsOptional() @Transform(bool)
  serves?: boolean;
}

export class WorkPlaceDto extends LatLngDto {
  @Transform(trim) @IsString() @Length(3, 255)
  address: string;
}

export class CreateRequestDto {
  @ValidateNested() @Type(() => WorkPlaceDto)
  work: WorkPlaceDto;

  @IsDateString()
  start_at: string;

  @IsInt() @Min(1) @Max(240)
  hours: number;

  @IsOptional() @Transform(trim) @IsString() @MaxLength(500)
  comment?: string;
}

export class RejectRequestDto {
  @IsOptional() @Transform(trim) @IsString() @MaxLength(255)
  reason?: string;
}
