import { Controller, Get, Inject, ServiceUnavailableException } from '@nestjs/common';
import { Pool } from 'pg';
import Redis from 'ioredis';
import { PG_POOL } from '../database/database.module';
import { REDIS_CLIENT } from '../redis/redis.tokens';

@Controller()
export class HealthController {
  constructor(@Inject(PG_POOL) private readonly pool: Pool, @Inject(REDIS_CLIENT) private readonly redis: Redis) {}

  @Get('health')
  async health() {
    try {
      await this.pool.query('SELECT 1');
      if (this.redis.status === 'wait') await this.redis.connect();
      await this.redis.ping();
      return { status: 'ok', dependencies: { postgres: 'ok', redis: 'ok' }, timestamp: new Date().toISOString() };
    } catch {
      throw new ServiceUnavailableException({ status: 'degraded', dependencies: { postgres: 'unknown', redis: 'unknown' } });
    }
  }
}
