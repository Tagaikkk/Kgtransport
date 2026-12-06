import { Controller, Get, Inject, Module } from '@nestjs/common';
import { ApiTags } from '@nestjs/swagger';
import { sql } from 'drizzle-orm';
import Redis from 'ioredis';
import { DB, Db } from '../../infrastructure/db/db.module';
import { REDIS } from '../../infrastructure/redis/redis.tokens';
import { Public } from '../../shared/auth/auth.decorators';
import { AppError } from '../../shared/errors/app-error';

@ApiTags('health')
@Controller('health')
export class HealthController {
  constructor(
    @Inject(DB) private readonly db: Db,
    @Inject(REDIS) private readonly redis: Redis,
  ) {}

  @Public()
  @Get()
  async check() {
    try {
      await Promise.all([this.db.execute(sql`SELECT 1`), this.redis.ping()]);
      return { status: 'ok' };
    } catch {
      throw new AppError('INTERNAL_ERROR', 503);
    }
  }
}

@Module({ controllers: [HealthController] })
export class HealthModule {}
