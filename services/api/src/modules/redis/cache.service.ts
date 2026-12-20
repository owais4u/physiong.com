import { Inject, Injectable, Logger } from '@nestjs/common';
import Redis from 'ioredis';
import { REDIS_CLIENT } from './redis.tokens';

@Injectable()
export class CacheService {
  private readonly logger = new Logger(CacheService.name);
  private readonly inFlight = new Map<string, Promise<unknown>>();
  private connection?: Promise<void>;
  private lastWarning = 0;
  private readonly maxInFlight = this.positiveInteger(process.env.REDIS_CACHE_MAX_INFLIGHT, 1000);

  constructor(@Inject(REDIS_CLIENT) private readonly redis: Redis) {}

  async getOrSet<T>(key: string, ttlSeconds: number, load: () => Promise<T>): Promise<T> {
    if (!Number.isSafeInteger(ttlSeconds) || ttlSeconds < 1) {
      throw new RangeError('Cache TTL must be a positive integer in seconds');
    }
    const existing = this.inFlight.get(key);
    if (existing) return existing as Promise<T>;

    const pending = this.readThrough(key, ttlSeconds, load);
    if (this.inFlight.size >= this.maxInFlight) return pending;
    this.inFlight.set(key, pending);
    try {
      return await pending;
    } finally {
      if (this.inFlight.get(key) === pending) this.inFlight.delete(key);
    }
  }

  private async readThrough<T>(key: string, ttlSeconds: number, load: () => Promise<T>): Promise<T> {
    if (await this.ready()) {
      try {
        const cached = await this.redis.get(key);
        if (cached !== null) return JSON.parse(cached) as T;
      } catch {
        this.warnUnavailable();
      }
    }

    // Loader errors propagate to the caller. Redis is never the source of truth.
    const value = await load();
    if (await this.ready()) {
      try {
        const serialized = JSON.stringify(value);
        if (serialized !== undefined) await this.redis.set(key, serialized, 'EX', ttlSeconds);
      } catch {
        this.warnUnavailable();
      }
    }
    return value;
  }

  private async ready(): Promise<boolean> {
    if (this.redis.status === 'ready') return true;
    if (this.redis.status === 'wait' && !this.connection) {
      this.connection = this.redis.connect().finally(() => { this.connection = undefined; });
    }
    if (this.connection) {
      try { await this.connection; } catch { this.warnUnavailable(); }
    }
    return this.isReady();
  }

  private isReady(): boolean {
    return this.redis.status === 'ready';
  }

  private warnUnavailable(): void {
    const now = Date.now();
    if (now - this.lastWarning < 30_000) return;
    this.lastWarning = now;
    this.logger.warn('Cache operation failed; serving data from the source when available.');
  }

  private positiveInteger(value: string | undefined, fallback: number): number {
    const parsed = Number(value);
    return Number.isSafeInteger(parsed) && parsed > 0 ? parsed : fallback;
  }
}
