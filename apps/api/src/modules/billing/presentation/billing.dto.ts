import { Type } from 'class-transformer';
import { IsBoolean, IsIn, IsInt, IsNumber, IsOptional, IsString, Length, Max, MaxLength, Min, NotEquals } from 'class-validator';
import { serviceModule, ServiceModule } from '../../../infrastructure/db/schema';

export class TopupDto {
  /** Тыйыны */
  @IsInt() @Min(1)
  amount: number;

  @IsString() @MaxLength(24)
  provider: string;
}

export class BuyShiftDto {
  @IsIn(serviceModule.enumValues)
  module: ServiceModule;

  /** Повтор запроса с тем же ключом не купит вторую смену */
  @IsOptional() @IsString() @Length(8, 64)
  idempotency_key?: string;
}

export class HistoryQueryDto {
  @IsOptional() @Type(() => Number) @IsInt() @Min(1)
  before_id?: number;

  @IsOptional() @Type(() => Number) @IsInt() @Min(1) @Max(100)
  limit?: number;
}

export class UpdateTariffDto {
  @IsOptional() @IsInt() @Min(1)
  shift_price?: number | null;

  @IsOptional() @IsInt() @Min(1) @Max(720)
  shift_hours?: number;

  @IsOptional() @IsNumber({ maxDecimalPlaces: 2 }) @Min(0) @Max(100)
  commission_percent?: number;

  @IsOptional() @IsInt() @Min(0)
  commission_fixed?: number;

  @IsOptional() @IsInt() @Min(0)
  min_balance_to_work?: number;

  @IsOptional() @IsBoolean()
  is_active?: boolean;
}

export class AdjustWalletDto {
  /** Тыйыны: + начисление, − списание */
  @IsInt() @NotEquals(0) @Min(-10_000_000) @Max(10_000_000)
  amount: number;

  @IsString() @Length(3, 255)
  reason: string;
}

export class PaymentsQueryDto {
  @IsOptional() @IsIn(['created', 'pending', 'succeeded', 'failed', 'cancelled', 'refunded'])
  status?: 'created' | 'pending' | 'succeeded' | 'failed' | 'cancelled' | 'refunded';

  @IsOptional() @Type(() => Number) @IsInt() @Min(1) @Max(200)
  limit?: number;
}
