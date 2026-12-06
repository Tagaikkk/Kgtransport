import { Transform, Type } from 'class-transformer';
import { IsDateString, IsIn, IsInt, IsOptional, IsString, IsUUID, Length, Max, MaxLength, Min, ValidateNested } from 'class-validator';
import { LatLngDto } from '../../../shared/geo/geo';
import { CARGO_TYPES, CargoType, NEARBY_MAX_KM } from '../domain/cargo';

const trim = ({ value }: { value: unknown }) => (typeof value === 'string' ? value.trim() : value);

export class PlaceDto extends LatLngDto {
  @Transform(trim) @IsString() @Length(3, 255)
  address: string;
}

export class CreateCargoOrderDto {
  /** Нужный тип машины; без поля — любой грузовой */
  @IsOptional() @IsString() @MaxLength(32)
  category_code?: string;

  @ValidateNested() @Type(() => PlaceDto)
  pickup: PlaceDto;

  @ValidateNested() @Type(() => PlaceDto)
  dropoff: PlaceDto;

  /** Без поля — «сейчас» */
  @IsOptional() @IsDateString()
  scheduled_at?: string;

  @IsIn(CARGO_TYPES)
  cargo_type: CargoType;

  @IsOptional() @Transform(trim) @IsString() @MaxLength(500)
  description?: string;

  @IsOptional() @IsInt() @Min(1) @Max(100_000)
  weight_kg?: number;

  @IsOptional() @IsInt() @Min(0) @Max(10)
  loaders_needed?: number;

  /** Тыйыны */
  @IsInt() @Min(100) @Max(100_000_000)
  offered_price: number;
}

export class RaisePriceDto {
  @IsInt() @Min(100) @Max(100_000_000)
  price: number;
}

export class CancelDto {
  @IsOptional() @Transform(trim) @IsString() @MaxLength(255)
  reason?: string;
}

export class PresenceDto extends LatLngDto {
  @IsUUID()
  vehicle_id: string;

  @IsIn(['free', 'offline'])
  status: 'free' | 'offline';
}

export class NearbyDto extends LatLngDto {
  @IsOptional() @Type(() => Number) @IsInt() @Min(1) @Max(NEARBY_MAX_KM)
  radius_km?: number;
}

export class OfferDto {
  @IsUUID()
  vehicle_id: string;

  /** Без цены — «Возьму за вашу цену» */
  @IsOptional() @IsInt() @Min(100) @Max(100_000_000)
  price?: number;

  @IsOptional() @IsInt() @Min(1) @Max(600)
  eta_minutes?: number;
}

export class AdvanceDto {
  @IsIn(['arrived', 'loading', 'in_transit', 'completed'])
  status: 'arrived' | 'loading' | 'in_transit' | 'completed';
}
