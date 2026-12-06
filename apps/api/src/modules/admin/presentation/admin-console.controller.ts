import { Controller, Get, Param, ParseUUIDPipe, Query } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import { IsIn, IsInt, IsOptional, IsString, Max, MaxLength, Min } from 'class-validator';
import { serviceModule, ServiceModule } from '../../../infrastructure/db/schema';
import { AdminOnly } from '../../../shared/auth/auth.decorators';
import { AdminConsoleQuery } from '../infrastructure/admin-console.query';

class UsersQueryDto {
  @IsOptional() @IsString() @MaxLength(60)
  q?: string;

  @IsOptional() @Type(() => Number) @IsInt() @Min(1) @Max(200)
  limit?: number;
}

class DealsQueryDto {
  @IsIn(serviceModule.enumValues)
  module: ServiceModule;

  @IsOptional() @Type(() => Number) @IsInt() @Min(1) @Max(200)
  limit?: number;
}

@ApiTags('admin: console')
@ApiBearerAuth()
@Controller('admin')
export class AdminConsoleController {
  constructor(private readonly query: AdminConsoleQuery) {}

  @AdminOnly('moderator', 'support', 'finance')
  @Get('stats')
  stats() {
    return this.query.stats();
  }

  @AdminOnly('support', 'finance', 'moderator')
  @Get('users')
  users(@Query() q: UsersQueryDto) {
    return this.query.users(q.q ?? '', q.limit ?? 50);
  }

  @AdminOnly('support', 'finance', 'moderator')
  @Get('users/:id')
  user(@Param('id', ParseUUIDPipe) id: string) {
    return this.query.user(id);
  }

  @AdminOnly('support', 'finance')
  @Get('deals')
  deals(@Query() q: DealsQueryDto) {
    return this.query.deals(q.module, q.limit ?? 50);
  }
}
