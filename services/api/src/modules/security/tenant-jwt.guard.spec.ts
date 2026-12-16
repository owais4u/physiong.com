import { ExecutionContext } from '@nestjs/common';
import { createDevelopmentToken, TenantJwtGuard } from './tenant-jwt.guard';

describe('TenantJwtGuard', () => {
  const secret = 'local-test-secret-that-is-long-enough-for-the-test';
  const tenantId = '00000000-0000-4000-8000-000000000001';
  const guard = new TenantJwtGuard();
  const makeContext = (authorization?: string) => {
    const request: { headers: Record<string, string>; principal?: unknown } = { headers: {} };
    if (authorization) request.headers.authorization = authorization;
    return {
      switchToHttp: () => ({ getRequest: () => request }),
      request,
    } as unknown as ExecutionContext & { request: typeof request };
  };

  beforeEach(() => {
    process.env.AUTH_JWT_SECRET = secret;
    delete process.env.AUTH_JWT_ISSUER;
    delete process.env.AUTH_JWT_AUDIENCE;
  });

  it('accepts a correctly signed token and sets the tenant principal', () => {
    const token = createDevelopmentToken('user-id', tenantId, 'tenant_admin', secret);
    const context = makeContext(`Bearer ${token}`);
    expect(guard.canActivate(context)).toBe(true);
    expect(context.request.principal).toMatchObject({ sub: 'user-id', tenantId, role: 'tenant_admin' });
  });

  it('rejects unsigned requests and bad signatures', () => {
    expect(() => guard.canActivate(makeContext())).toThrow('A valid bearer token is required.');
    const token = createDevelopmentToken('user-id', tenantId, 'tenant_admin', secret);
    expect(() => guard.canActivate(makeContext(`Bearer ${token.slice(0, -2)}xx`))).toThrow('invalid or expired');
  });
});
