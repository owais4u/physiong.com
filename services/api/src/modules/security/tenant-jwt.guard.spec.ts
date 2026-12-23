import { ExecutionContext, UnauthorizedException } from '@nestjs/common';
import { Pool, PoolClient } from 'pg';
import { createDevelopmentToken, TenantJwtGuard } from './tenant-jwt.guard';

describe('TenantJwtGuard', () => {
  const secret = 'local-test-secret-that-is-long-enough-for-the-test';
  const tenantId = '00000000-0000-4000-8000-000000000001';
  const row = { user_id: 'internal-user-id', tenant_id: tenantId, role: 'practitioner' };
  let query: jest.Mock;
  let guard: TenantJwtGuard;

  const makeContext = (authorization?: string, requestedTenant?: string) => {
    const headers: Record<string, string> = {};
    if (authorization) headers.authorization = authorization;
    if (requestedTenant) headers['x-tenant-id'] = requestedTenant;
    const request: { headers: Record<string, string>; principal?: unknown } = { headers };
    return {
      switchToHttp: () => ({ getRequest: () => request }),
      request,
    } as unknown as ExecutionContext & { request: typeof request };
  };

  beforeEach(() => {
    query = jest.fn(async (sql: string) => {
      if (sql.includes('SELECT u.id AS user_id')) return { rows: [row], rowCount: 1 };
      return { rows: [], rowCount: 0 };
    });
    const client = { query, release: jest.fn() } as unknown as PoolClient;
    const pool = { connect: jest.fn(async () => client) } as unknown as Pool;
    guard = new TenantJwtGuard(pool);
    process.env.NODE_ENV = 'test';
    process.env.ALLOW_DEV_TOKENS = 'true';
    process.env.AUTH_JWT_SECRET = secret;
    delete process.env.AUTH_JWT_ISSUER;
    delete process.env.AUTH_JWT_AUDIENCE;
  });

  it('validates a local development token and resolves the principal from active tenant membership', async () => {
    const token = createDevelopmentToken('physiong:subject', tenantId, 'platform_admin', secret);
    const context = makeContext(`Bearer ${token}`);

    await expect(guard.canActivate(context)).resolves.toBe(true);
    expect(context.request.principal).toMatchObject({ sub: row.user_id, tenantId, role: row.role });
    expect(query).toHaveBeenCalledWith(expect.stringContaining('m.status = \'active\''), ['physiong:subject', tenantId]);
  });

  it('rejects unsigned requests', async () => {
    await expect(guard.canActivate(makeContext())).rejects.toBeInstanceOf(UnauthorizedException);
  });

  it('rejects a token with an invalid signature', async () => {
    const token = createDevelopmentToken('physiong:subject', tenantId, 'tenant_admin', secret);
    await expect(guard.canActivate(makeContext(`Bearer ${token.slice(0, -2)}xx`))).rejects.toBeInstanceOf(UnauthorizedException);
    expect(query).not.toHaveBeenCalledWith(expect.stringContaining('SELECT u.id AS user_id'), expect.anything());
  });

  it('rejects a tenant without an active membership', async () => {
    query.mockImplementation(async (sql: string) => sql.includes('SELECT u.id AS user_id') ? { rows: [], rowCount: 0 } : { rows: [], rowCount: 0 });
    const token = createDevelopmentToken('physiong:subject', tenantId, 'tenant_admin', secret);
    await expect(guard.canActivate(makeContext(`Bearer ${token}`))).rejects.toBeInstanceOf(UnauthorizedException);
  });

  it('requires a valid tenant UUID before querying membership', async () => {
    const token = createDevelopmentToken('physiong:subject', tenantId, 'tenant_admin', secret);
    await expect(guard.canActivate(makeContext(`Bearer ${token}`, 'invalid'))).rejects.toBeInstanceOf(UnauthorizedException);
    expect(query).not.toHaveBeenCalledWith(expect.stringContaining('SELECT u.id AS user_id'), expect.anything());
  });
});
