import { Inject, Injectable } from '@nestjs/common';
import Redis from 'ioredis';
import { REDIS } from './redis.tokens';

export interface RateLimitResult { allowed: boolean; count: number; retryAfter: number }

@Injectable()
export class RateLimiter {
  constructor(@Inject(REDIS) private readonly redis: Redis) {}

  /** Фиксированное окно: INCR + EXPIRE NX (окно стартует с первого запроса). */
  async hit(key: string, limit: number, windowSec: number): Promise<RateLimitResult> {
    const res = await this.redis.multi().incr(key).expire(key, windowSec, 'NX').ttl(key).exec();
    const count = Number(res?.[0]?.[1] ?? 0);
    const ttl = Math.max(Number(res?.[2]?.[1] ?? windowSec), 1);
    return { allowed: count <= limit, count, retryAfter: count <= limit ? 0 : ttl };
  }

  /** Кулдаун: 0 — захвачен сейчас, иначе секунд до следующей попытки. */
  async cooldown(key: string, seconds: number): Promise<number> {
    const ok = await this.redis.set(key, '1', 'EX', seconds, 'NX');
    if (ok === 'OK') return 0;
    return Math.max(await this.redis.ttl(key), 1);
  }

  async release(key: string): Promise<void> {
    await this.redis.del(key);
  }
}
