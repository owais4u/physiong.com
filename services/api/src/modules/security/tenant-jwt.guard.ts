import { CanActivate, ExecutionContext, Injectable, UnauthorizedException } from '@nestjs/common';
import { createHmac, timingSafeEqual } from 'node:crypto';

export type TenantPrincipal = { sub: string; tenantId: string; role: string; exp: number; iss: string; aud: string };
export type RequestWithPrincipal = { headers: { authorization?: string }; principal?: TenantPrincipal };

function decodePart(value: string): Buffer {
  return Buffer.from(value.replace(/-/g, '+').replace(/_/g, '/'), 'base64');
}

@Injectable()
export class TenantJwtGuard implements CanActivate {
  canActivate(context: ExecutionContext): boolean {
    const request = context.switchToHttp().getRequest<RequestWithPrincipal>();
    const secret = process.env.AUTH_JWT_SECRET;
    const token = request.headers.authorization?.match(/^Bearer (.+)$/i)?.[1];
    if (!secret || !token) throw new UnauthorizedException('A valid bearer token is required.');
    try {
      const [header, payload, signature] = token.split('.');
      if (!header || !payload || !signature) throw new Error('Malformed token');
      const protectedHeader = JSON.parse(decodePart(header).toString('utf8')) as { alg?: string };
      if (protectedHeader.alg !== 'HS256') throw new Error('Unsupported algorithm');
      const expected = createHmac('sha256', secret).update(`${header}.${payload}`).digest();
      const received = decodePart(signature);
      if (expected.length !== received.length || !timingSafeEqual(expected, received)) throw new Error('Invalid signature');
      const principal = JSON.parse(decodePart(payload).toString('utf8')) as TenantPrincipal;
      if (!principal.sub || !principal.tenantId || !principal.role || !Number.isInteger(principal.exp) || principal.exp <= Date.now() / 1000) throw new Error('Invalid claims');
      if (principal.iss !== (process.env.AUTH_JWT_ISSUER ?? 'physiong-api') || principal.aud !== (process.env.AUTH_JWT_AUDIENCE ?? 'physiong-api')) throw new Error('Invalid token issuer or audience');
      request.principal = principal;
      return true;
    } catch {
      throw new UnauthorizedException('The bearer token is invalid or expired.');
    }
  }
}

export function createDevelopmentToken(subject: string, tenantId: string, role: string, secret: string): string {
  const encode = (value: unknown) => Buffer.from(JSON.stringify(value)).toString('base64url');
  const header = encode({ alg: 'HS256', typ: 'JWT' });
  const payload = encode({ sub: subject, tenantId, role, iss: 'physiong-api', aud: 'physiong-api', exp: Math.floor(Date.now() / 1000) + 900 });
  const signature = createHmac('sha256', secret).update(`${header}.${payload}`).digest('base64url');
  return `${header}.${payload}.${signature}`;
}
