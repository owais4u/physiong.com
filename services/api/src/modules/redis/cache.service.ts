import { Inject, Injectable } from '@nestjs/common';
import Redis from 'ioredis';
import { REDIS_CLIENT } from './redis.tokens';

@Injectable()
export class CacheService {
  constructor(@Inject(REDIS_CLIENT) private readonly redis: Redis) {}

  async getOrSet<T>(key: string, ttlSeconds: number, load: () => Promise<T>): Promise<T> {
    try {
      if (this.redis.status === 'wait') await this.redis.connect();
      const cached = await this.redis.get(key);
      if (cached !== null) return JSON.parse(cached) as T;
    } catch {
      // Cache outages must not make non-clinical read endpoints unavailable.
    }
    const value = await load();
    try { await this.redis.set(key, JSON.stringify(value), 'EX', ttlSeconds); } catch { /* The database remains the source of truth. */ }
    return value;
  }
}
