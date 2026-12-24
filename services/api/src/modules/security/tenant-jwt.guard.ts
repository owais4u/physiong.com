import { CanActivate, ExecutionContext, Inject, Injectable, ServiceUnavailableException, UnauthorizedException } from '@nestjs/common';
import { createHmac, timingSafeEqual } from 'node:crypto';
import type { JWTPayload } from 'jose';
import { Pool, QueryResultRow } from 'pg';
import { PG_POOL } from '../database/database.module';
import { withTenant } from '../database/tenant-query';

export type TenantPrincipal = { sub: string; tenantId: string; role: string; exp: number; iss: string; aud: string };
export type RequestWithPrincipal = { headers: { authorization?: string; 'x-tenant-id'?: string }; principal?: TenantPrincipal };
type IdentityClaims = JWTPayload & { tenantId?: unknown };
type MembershipRow = QueryResultRow & { user_id: string; tenant_id: string; role: string };

const TENANT_ID_PATTERN = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;
function decodePart(value: string): Buffer {
  return Buffer.from(value.replace(/-/g, '+').replace(/_/g, '/'), 'base64');
}

function verifyDevelopmentToken(token: string, secret: string): IdentityClaims {
  const [header, payload, signature] = token.split('.');
  if (!header || !payload || !signature) throw new Error('Malformed local token');
  const protectedHeader = JSON.parse(decodePart(header).toString('utf8')) as { alg?: string };
  if (protectedHeader.alg !== 'HS256') throw new Error('Unsupported local token algorithm');
  const expected = createHmac('sha256', secret).update(`${header}.${payload}`).digest();
  const received = decodePart(signature);
  if (expected.length !== received.length || !timingSafeEqual(expected, received)) throw new Error('Invalid local token signature');
  const claims = JSON.parse(decodePart(payload).toString('utf8')) as IdentityClaims;
  if (!claims.sub || typeof claims.exp !== 'number' || claims.exp <= Date.now() / 1000) throw new Error('Invalid or expired local token');
  if (claims.iss !== (process.env.AUTH_JWT_ISSUER ?? 'physiong-api') || claims.aud !== (process.env.AUTH_JWT_AUDIENCE ?? 'physiong-api')) throw new Error('Invalid local token issuer or audience');
  return claims;
}

async function verifySessionToken(token: string): Promise<IdentityClaims> {
  if (process.env.ALLOW_DEV_TOKENS === 'true' && process.env.NODE_ENV !== 'production') {
    const developmentSecret = process.env.AUTH_JWT_SECRET;
    if (!developmentSecret || developmentSecret.length < 32) throw new Error('Local token signing is not configured');
    return verifyDevelopmentToken(token, developmentSecret);
  }

  const { jwtVerify } = await import('jose');
  const secret = process.env.AUTH_JWT_SECRET;
  if (!secret || secret.length < 32) throw new Error('Session signing is not configured');
  const { payload } = await jwtVerify(token, new TextEncoder().encode(secret), {
    issuer: process.env.AUTH_JWT_ISSUER ?? 'physiong-api',
    audience: process.env.AUTH_JWT_AUDIENCE ?? 'physiong-api',
    algorithms: ['HS256'],
  });
  if (!payload.sub) throw new Error('Token has no subject');
  return payload as IdentityClaims;
}

@Injectable()
export class TenantJwtGuard implements CanActivate {
  constructor(@Inject(PG_POOL) private readonly pool: Pool) {}

  async canActivate(context: ExecutionContext): Promise<boolean> {
    const request = context.switchToHttp().getRequest<RequestWithPrincipal>();
    const token = request.headers.authorization?.match(/^Bearer\s+(.+)$/i)?.[1];
    if (!token) throw new UnauthorizedException('A valid bearer token is required.');

    let claims: IdentityClaims;
    try {
      claims = await verifySessionToken(token);
    } catch {
      throw new UnauthorizedException('The bearer token is invalid, expired, or not issued for this API.');
    }

    const requestedTenant = request.headers['x-tenant-id'] ?? claims.tenantId;
    if (typeof requestedTenant !== 'string' || !TENANT_ID_PATTERN.test(requestedTenant)) {
      throw new UnauthorizedException('A valid tenant context is required.');
    }

    let membership: MembershipRow | undefined;
    try {
      const result = await withTenant<MembershipRow>(this.pool, requestedTenant, (client) =>
        client.query<MembershipRow>(
          `SELECT u.id AS user_id, m.tenant_id, m.role
           FROM app.users u
           JOIN app.tenant_memberships m ON m.user_id = u.id
           WHERE u.identity_subject = $1 AND u.active = true AND m.status = 'active' AND m.tenant_id = $2
           LIMIT 1`,
          [claims.sub, requestedTenant],
        ),
      );
      membership = result.rows[0];
    } catch {
      throw new ServiceUnavailableException('Tenant access could not be verified.');
    }
    if (!membership) throw new UnauthorizedException('This account has no active membership in the requested tenant.');

    request.principal = {
      sub: membership.user_id,
      tenantId: membership.tenant_id,
      role: membership.role,
      exp: claims.exp ?? 0,
      iss: typeof claims.iss === 'string' ? claims.iss : '',
      aud: Array.isArray(claims.aud) ? claims.aud[0] ?? '' : claims.aud ?? '',
    };
    return true;
  }
}

export function createDevelopmentToken(subject: string, tenantId: string, role: string, secret: string): string {
  const encode = (value: unknown) => Buffer.from(JSON.stringify(value)).toString('base64url');
  const header = encode({ alg: 'HS256', typ: 'JWT' });
  const payload = encode({ sub: subject, tenantId, role, iss: process.env.AUTH_JWT_ISSUER ?? 'physiong-api', aud: process.env.AUTH_JWT_AUDIENCE ?? 'physiong-api', exp: Math.floor(Date.now() / 1000) + 900 });
  const signature = createHmac('sha256', secret).update(`${header}.${payload}`).digest('base64url');
  return `${header}.${payload}.${signature}`;
}
