import { Global, Inject, Injectable, Module, OnApplicationShutdown } from '@nestjs/common';
import Redis from 'ioredis';
import { CacheService } from './cache.service';
import { REDIS_CLIENT } from './redis.tokens';

@Injectable()
class RedisShutdown implements OnApplicationShutdown {
  constructor(@Inject(REDIS_CLIENT) private readonly redis: Redis) {}
  async onApplicationShutdown() {
    if (this.redis.status === 'ready') {
      try { await this.redis.quit(); } catch { this.redis.disconnect(); }
    } else {
      this.redis.disconnect();
    }
  }
}

@Global()
@Module({
  providers: [CacheService, RedisShutdown, {
    provide: REDIS_CLIENT,
    useFactory: () => new Redis(process.env.REDIS_URL ?? 'redis://localhost:6379', {
      password: process.env.REDIS_PASSWORD || undefined,
      lazyConnect: true,
      connectTimeout: 1000,
      commandTimeout: 500,
      enableOfflineQueue: false,
      maxRetriesPerRequest: 2,
      enableReadyCheck: true,
      retryStrategy: (attempt) => Math.min(attempt * 200, 2_000),
    }),
  }],
  exports: [REDIS_CLIENT, CacheService],
})
export class RedisModule {}
