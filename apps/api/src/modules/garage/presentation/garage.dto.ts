import { Transform, Type } from 'class-transformer';
import {
  IsIn, IsInt, IsNumber, IsObject, IsOptional, IsString, IsUUID, Length, Matches, Max, MaxLength, Min, ValidateIf, ValidateNested,
} from 'class-validator';
import { VEHICLE_PHOTO_KINDS, VehiclePhotoKind } from '../../../infrastructure/db/schema';

const trim = ({ value }: { value: unknown }) => (typeof value === 'string' ? value.trim().replace(/\s+/g, ' ') : value);
const thisYear = new Date().getFullYear();

export class VehicleSpecsDto {
  @IsOptional() @ValidateIf((_, v) => v !== null) @IsInt() @Min(1) @Max(60)
  seats?: number | null;

  @IsOptional() @ValidateIf((_, v) => v !== null) @IsInt() @Min(50) @Max(100_000)
  payload_kg?: number | null;

  @IsOptional() @ValidateIf((_, v) => v !== null) @IsNumber({ maxDecimalPlaces: 1 }) @Min(0.1) @Max(9999)
  cargo_volume_m3?: number | null;

  @IsOptional() @ValidateIf((_, v) => v !== null) @IsNumber({ maxDecimalPlaces: 1 }) @Min(0.1) @Max(9999)
  lift_capacity_t?: number | null;

  @IsOptional() @ValidateIf((_, v) => v !== null) @IsNumber({ maxDecimalPlaces: 1 }) @Min(0.1) @Max(9999)
  boom_reach_m?: number | null;

  @IsOptional() @ValidateIf((_, v) => v !== null) @IsNumber({ maxDecimalPlaces: 2 }) @Min(0.01) @Max(99)
  bucket_volume_m3?: number | null;
}

export class CreateVehicleDto {
  @Matches(/^[a-z0-9_]{2,32}$/)
  category_code: string;

  @Transform(trim) @IsString() @Length(1, 48)
  make: string;

  @Transform(trim) @IsString() @Length(1, 48)
  model: string;

  @IsOptional() @ValidateIf((_, v) => v !== null) @IsInt() @Min(1960) @Max(thisYear + 1)
  year?: number | null;

  @IsOptional() @ValidateIf((_, v) => v !== null) @Transform(trim) @IsString() @MaxLength(32)
  color?: string | null;

  /** Любой формат: "01 KG 123 ABC" → нормализуется в "01KG123ABC" */
  @IsString() @Length(4, 20)
  plate_number: string;

  @IsOptional() @IsObject() @ValidateNested() @Type(() => VehicleSpecsDto)
  specs?: VehicleSpecsDto;

  /** Доп. характеристики вне типизированных колонок (тип кузова, наличие гидроборта и т.п.) */
  @IsOptional() @IsObject()
  extra_specs?: Record<string, unknown>;
}

export class UpdateVehicleDto {
  @IsOptional() @Matches(/^[a-z0-9_]{2,32}$/)
  category_code?: string;

  @IsOptional() @Transform(trim) @IsString() @Length(1, 48)
  make?: string;

  @IsOptional() @Transform(trim) @IsString() @Length(1, 48)
  model?: string;

  @IsOptional() @ValidateIf((_, v) => v !== null) @IsInt() @Min(1960) @Max(thisYear + 1)
  year?: number | null;

  @IsOptional() @ValidateIf((_, v) => v !== null) @Transform(trim) @IsString() @MaxLength(32)
  color?: string | null;

  @IsOptional() @IsString() @Length(4, 20)
  plate_number?: string;

  @IsOptional() @IsObject() @ValidateNested() @Type(() => VehicleSpecsDto)
  specs?: VehicleSpecsDto;

  @IsOptional() @IsObject()
  extra_specs?: Record<string, unknown>;
}

export class AddPhotoDto {
  @IsString() @MaxLength(200)
  file_key: string;

  @IsOptional() @IsIn(VEHICLE_PHOTO_KINDS)
  kind?: VehiclePhotoKind;
}

export class SetActiveVehicleDto {
  @IsUUID()
  vehicle_id: string;
}

export class CategoriesQueryDto {
  @IsOptional() @IsIn(['intercity', 'cargo', 'special'])
  module?: 'intercity' | 'cargo' | 'special';
}
