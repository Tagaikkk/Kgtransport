import { Transform, Type } from 'class-transformer';
import {
  ArrayMaxSize, ArrayMinSize, IsBoolean, IsDateString, IsIn, IsInt, IsOptional, IsString, IsUUID, Matches, Max, MaxLength, Min,
  ValidateIf, ValidateNested,
} from 'class-validator';
import { LatLngDto } from '../../../shared/geo/geo';
import { MAX_ROUTE_POINTS } from '../domain/route';

const trim = ({ value }: { value: unknown }) => (typeof value === 'string' ? value.trim() : value);

export class RoutePointDto {
  @IsInt() @Min(1)
  locality_id: number;

  /** Тыйыны: цена места от начала маршрута до этого пункта (0 у первого) */
  @IsInt() @Min(0) @Max(10_000_000)
  price_from_origin: number;
}

export class PublishTripDto {
  @IsUUID()
  vehicle_id: string;

  @IsDateString()
  departure_at: string;

  @IsInt() @Min(1) @Max(20)
  seats_total: number;

  @ValidateNested({ each: true }) @Type(() => RoutePointDto) @ArrayMinSize(2) @ArrayMaxSize(MAX_ROUTE_POINTS)
  route: RoutePointDto[];

  @IsOptional() @IsBoolean()
  accepts_parcels?: boolean;

  @IsOptional() @IsInt() @Min(1)
  parcel_price?: number;

  @IsOptional() @Transform(trim) @IsString() @MaxLength(255)
  pickup_address?: string;

  @IsOptional() @ValidateNested() @Type(() => LatLngDto)
  pickup_point?: LatLngDto;

  @IsOptional() @Transform(trim) @IsString() @MaxLength(500)
  comment?: string;
}

export class SearchTripsDto {
  @Type(() => Number) @IsInt() @Min(1)
  from: number;

  @Type(() => Number) @IsInt() @Min(1)
  to: number;

  /** YYYY-MM-DD по времени Бишкека; без даты — ближайшие 7 дней */
  @IsOptional() @Matches(/^\d{4}-\d{2}-\d{2}$/)
  date?: string;

  @IsOptional() @Type(() => Number) @IsInt() @Min(1) @Max(8)
  seats?: number;

  /** true — только поездки, которые берут посылки */
  @IsOptional() @Transform(({ value }) => value === true || value === 'true')
  parcels?: boolean;
}

export class BookDto {
  @IsIn(['seat', 'parcel'])
  kind: 'seat' | 'parcel';

  @IsInt() @Min(1)
  from_locality_id: number;

  @IsInt() @Min(1)
  to_locality_id: number;

  @ValidateIf((o: BookDto) => o.kind === 'seat') @IsInt() @Min(1) @Max(8)
  seats?: number;

  @ValidateIf((o: BookDto) => o.kind === 'parcel') @Transform(trim) @IsString() @MaxLength(255)
  parcel_description?: string;

  @IsOptional() @Transform(trim) @IsString() @MaxLength(120)
  recipient_name?: string;

  @ValidateIf((o: BookDto) => o.kind === 'parcel') @Matches(/^\+996\d{9}$/)
  recipient_phone?: string;

  @IsOptional() @Transform(trim) @IsString() @MaxLength(500)
  comment?: string;
}
