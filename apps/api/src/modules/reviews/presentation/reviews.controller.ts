import { Body, Controller, Get, Param, ParseUUIDPipe, Post, Query } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { Transform, Type } from 'class-transformer';
import { IsIn, IsInt, IsOptional, IsString, IsUUID, Max, MaxLength, Min } from 'class-validator';
import { serviceModule, ServiceModule } from '../../../infrastructure/db/schema';
import { AuthUser, CurrentUser, Public } from '../../../shared/auth/auth.decorators';
import { ReviewsService } from '../application/reviews.service';

class CreateReviewDto {
  @IsIn(serviceModule.enumValues)
  module: ServiceModule;

  /** booking / cargo_order / equipment_request */
  @IsUUID()
  entity_id: string;

  @IsInt() @Min(1) @Max(5)
  rating: number;

  @IsOptional() @Transform(({ value }) => (typeof value === 'string' ? value.trim() : value)) @IsString() @MaxLength(1000)
  comment?: string;
}

class ListReviewsDto {
  @IsOptional() @IsIn(['driver', 'client'])
  role?: 'driver' | 'client';

  @IsOptional() @Type(() => Number) @IsInt() @Min(1) @Max(100)
  limit?: number;
}

@ApiTags('reviews')
@ApiBearerAuth()
@Controller()
export class ReviewsController {
  constructor(private readonly reviews: ReviewsService) {}

  @Post('reviews')
  async create(@CurrentUser() u: AuthUser, @Body() dto: CreateReviewDto) {
    const r = await this.reviews.create(u.id, { module: dto.module, entityId: dto.entity_id, rating: dto.rating, comment: dto.comment || null });
    return { target_id: r.targetId, target_role: r.targetRole };
  }

  @Public()
  @Get('users/:id/reviews')
  list(@Param('id', ParseUUIDPipe) id: string, @Query() q: ListReviewsDto) {
    return this.reviews.list(id, q.role ?? 'driver', q.limit ?? 20);
  }
}
