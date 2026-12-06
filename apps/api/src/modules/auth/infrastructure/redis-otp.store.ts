import { Inject, Injectable } from '@nestjs/common';
import Redis from 'ioredis';
import { REDIS } from '../../../infrastructure/redis/redis.tokens';
import { OtpStore } from '../domain/otp-store';

// EXISTS + HINCRBY + HGET одной операцией: без гонок и без «воскрешения» истёкшего ключа
const REGISTER_ATTEMPT = `
if redis.call('EXISTS', KEYS[1]) == 0 then return nil end
local attempts = redis.call('HINCRBY', KEYS[1], 'attempts', 1)
local hash = redis.call('HGET', KEYS[1], 'hash')
return {attempts, hash}`;

@Injectable()
export class RedisOtpStore extends OtpStore {
  constructor(@Inject(REDIS) private readonly redis: Redis) {
    super();
  }

  private key(phone: string): string {
    return `otp:code:${phone}`;
  }

  async save(phone: string, codeHash: string, ttlSec: number): Promise<void> {
    const key = this.key(phone);
    await this.redis.multi().del(key).hset(key, { hash: codeHash, attempts: 0 }).expire(key, ttlSec).exec();
  }

  async registerAttempt(phone: string): Promise<{ attempts: number; codeHash: string } | null> {
    const res = (await this.redis.eval(REGISTER_ATTEMPT, 1, this.key(phone))) as [number, string] | null;
    return res ? { attempts: Number(res[0]), codeHash: res[1] } : null;
  }

  async delete(phone: string): Promise<void> {
    await this.redis.del(this.key(phone));
  }
}
