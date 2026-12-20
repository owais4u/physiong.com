import Redis from 'ioredis';
import { CacheService } from './cache.service';

describe('CacheService', () => {
  function createCache() {
    const redis = {
      status: 'ready',
      get: jest.fn<Promise<string | null>, [string]>().mockResolvedValue(null),
      set: jest.fn().mockResolvedValue('OK'),
      connect: jest.fn().mockResolvedValue(undefined),
    };
    return { redis, cache: new CacheService(redis as unknown as Redis) };
  }

  it('returns cached JSON without loading the source', async () => {
    const { redis, cache } = createCache();
    redis.get.mockResolvedValue('{"count":2}');
    const load = jest.fn();
    await expect(cache.getOrSet('directory', 60, load)).resolves.toEqual({ count: 2 });
    expect(load).not.toHaveBeenCalled();
  });

  it('coalesces concurrent misses and writes with a TTL', async () => {
    const { redis, cache } = createCache();
    const load = jest.fn(async () => ({ count: 3 }));
    const results = await Promise.all([
      cache.getOrSet('directory', 60, load),
      cache.getOrSet('directory', 60, load),
    ]);
    expect(results).toEqual([{ count: 3 }, { count: 3 }]);
    expect(load).toHaveBeenCalledTimes(1);
    expect(redis.set).toHaveBeenCalledWith('directory', '{"count":3}', 'EX', 60);
  });

  it('falls back to the source on read or write failure', async () => {
    const { redis, cache } = createCache();
    redis.get.mockRejectedValue(new Error('unavailable'));
    redis.set.mockRejectedValue(new Error('unavailable'));
    await expect(cache.getOrSet('directory', 60, async () => 42)).resolves.toBe(42);
  });

  it('reloads malformed cached values', async () => {
    const { redis, cache } = createCache();
    redis.get.mockResolvedValue('invalid json');
    await expect(cache.getOrSet('directory', 60, async () => 42)).resolves.toBe(42);
  });

  it('propagates source errors and permits subsequent loads', async () => {
    const { cache } = createCache();
    await expect(cache.getOrSet('directory', 60, async () => { throw new Error('source'); })).rejects.toThrow('source');
    await expect(cache.getOrSet('directory', 60, async () => 7)).resolves.toBe(7);
  });

  it('rejects invalid TTLs', async () => {
    const { cache } = createCache();
    await expect(cache.getOrSet('directory', 0, async () => 1)).rejects.toThrow(RangeError);
  });
});
