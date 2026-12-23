import { Body, Controller, HttpCode, HttpStatus, Inject, Post, Req, ServiceUnavailableException, UnauthorizedException, BadRequestException } from '@nestjs/common';
import { createHmac, randomInt, timingSafeEqual } from 'node:crypto';
import { SignJWT } from 'jose';
import type Redis from 'ioredis';
import type { Pool, QueryResultRow } from 'pg';
import { PG_POOL } from '../database/database.module';
import { withTenant } from '../database/tenant-query';
import { REDIS_CLIENT } from '../redis/redis.tokens';

type OtpChannel = 'email' | 'sms';
type StartBody = { channel?: unknown; identifier?: unknown };
type VerifyBody = StartBody & { code?: unknown };
type UserRow = QueryResultRow & { id: string; identity_subject: string; email: string; phone_e164: string | null; active: boolean; tenant_id: string; role: string };
const OTP_TTL_SECONDS = 300;
const SESSION_TTL_SECONDS = 8 * 60 * 60;
const GENERIC_START_MESSAGE = 'If the account is eligible, a one-time code has been sent.';

function normalize(channel: OtpChannel, value: unknown): string {
  if (typeof value !== 'string') throw new BadRequestException('Enter a valid email address or mobile number.');
  const normalized = value.trim();
  if (channel === 'email') {
    const email = normalized.toLowerCase();
    if (email.length > 254 || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) throw new BadRequestException('Enter a valid email address.');
    return email;
  }
  if (!/^\+[1-9]\d{7,14}$/.test(normalized)) throw new BadRequestException('Enter a mobile number with its country code in E.164 format, for example +919876543210.');
  return normalized;
}

function hmac(value: string): string {
  const secret = process.env.AUTH_JWT_SECRET;
  if (!secret || secret.length < 32) throw new ServiceUnavailableException('Secure sign-in is not configured.');
  return createHmac('sha256', secret).update(value).digest('hex');
}

async function incrementLimited(redis: Redis, key: string, limit: number, seconds: number): Promise<boolean> {
  const count = await redis.eval(
    "local n=redis.call('INCR',KEYS[1]); if n==1 then redis.call('EXPIRE',KEYS[1],ARGV[1]); end; return n",
    1, key, String(seconds),
  );
  return Number(count) <= limit;
}

@Controller('auth/otp')
export class OtpAuthController {
  constructor(@Inject(PG_POOL) private readonly pool: Pool, @Inject(REDIS_CLIENT) private readonly redis: Redis) {}

  private tenantId(): string {
    const id = process.env.AUTH_DEFAULT_TENANT_ID;
    if (!id || !/^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(id)) {
      throw new ServiceUnavailableException('The default tenant is not configured for sign-in.');
    }
    return id;
  }

  private async findUser(channel: OtpChannel, contact: string): Promise<UserRow | undefined> {
    const tenantId = this.tenantId();
    const result = await withTenant<UserRow>(this.pool, tenantId, (client) => client.query<UserRow>(
      `SELECT u.id, u.identity_subject, u.email, u.phone_e164, u.active, m.tenant_id, m.role
       FROM app.users u JOIN app.tenant_memberships m ON m.user_id = u.id
       WHERE u.active = true AND m.status = 'active' AND m.tenant_id = $1
         AND (($2 = 'email' AND lower(u.email) = $3) OR ($2 = 'sms' AND u.phone_e164 = $3))
       LIMIT 1`, [tenantId, channel, contact],
    ));
    return result.rows[0];
  }

  private async sendEmailCode(contact: string, code: string): Promise<void> {
    const apiKey = process.env.RESEND_API_KEY;
    const from = process.env.AUTH_EMAIL_FROM;
    if (!apiKey || !from) throw new ServiceUnavailableException('Email OTP delivery is not configured.');
    const response = await fetch('https://api.resend.com/emails', {
      method: 'POST',
      headers: { Authorization: `Bearer ${apiKey}`, 'Content-Type': 'application/json' },
      body: JSON.stringify({
        from,
        to: [contact],
        subject: 'Your PhysioNG sign-in code',
        text: `Your PhysioNG sign-in code is ${code}. It expires in 5 minutes. If you did not request this code, you can ignore this message.`,
      }),
      signal: AbortSignal.timeout(8_000),
    });
    if (!response.ok) throw new ServiceUnavailableException('The sign-in code could not be delivered. Try again shortly.');
  }

  private async sendSmsCode(contact: string): Promise<void> {
    const sid = process.env.TWILIO_ACCOUNT_SID;
    const token = process.env.TWILIO_AUTH_TOKEN;
    const service = process.env.TWILIO_VERIFY_SERVICE_SID;
    if (!sid || !token || !service) throw new ServiceUnavailableException('SMS OTP delivery is not configured.');
    const response = await fetch(`https://verify.twilio.com/v2/Services/${encodeURIComponent(service)}/Verifications`, {
      method: 'POST',
      headers: {
        Authorization: `Basic ${Buffer.from(`${sid}:${token}`).toString('base64')}`,
        'Content-Type': 'application/x-www-form-urlencoded',
      },
      body: new URLSearchParams({ To: contact, Channel: 'sms' }),
      signal: AbortSignal.timeout(8_000),
    });
    if (!response.ok) throw new ServiceUnavailableException('The sign-in code could not be delivered. Try again shortly.');
  }

  @Post('start')
  @HttpCode(HttpStatus.ACCEPTED)
  async start(@Body() body: StartBody, @Req() request: { ip?: string }) {
    const channel = body.channel;
    if (channel !== 'email' && channel !== 'sms') throw new BadRequestException('Choose email or SMS sign-in.');
    const contact = normalize(channel, body.identifier);
    const contactKey = hmac(`otp-contact:${channel}:${contact}`);
    const ip = request.ip ?? 'unknown';
    const ipKey = hmac(`otp-ip:${ip}`);
    try {
      if (!(await incrementLimited(this.redis, `otp:rate:contact:${contactKey}`, 3, 900)) ||
          !(await incrementLimited(this.redis, `otp:rate:ip:${ipKey}`, 120, 900))) {
        throw new BadRequestException('Too many code requests. Wait 15 minutes before trying again.');
      }
      const user = await this.findUser(channel, contact);
      if (!user) return { message: GENERIC_START_MESSAGE };
      try {
        if (channel === 'email') {
          const code = String(randomInt(0, 1_000_000)).padStart(6, '0');
          await this.redis.set(`otp:email:${contactKey}`, hmac(`otp-code:${contactKey}:${code}`), 'EX', OTP_TTL_SECONDS);
          try { await this.sendEmailCode(contact, code); }
          catch { await this.redis.del(`otp:email:${contactKey}`); }
        } else {
          await this.sendSmsCode(contact);
        }
      } catch (error) {
        if (error instanceof BadRequestException) throw error;
        // Keep provider readiness and account existence from being distinguishable.
      }
      return { message: GENERIC_START_MESSAGE };
    } catch (error) {
      if (error instanceof BadRequestException || error instanceof ServiceUnavailableException) throw error;
      throw new ServiceUnavailableException('Secure sign-in is temporarily unavailable.');
    }
  }

  @Post('verify')
  @HttpCode(HttpStatus.OK)
  async verify(@Body() body: VerifyBody) {
    const channel = body.channel;
    if (channel !== 'email' && channel !== 'sms') throw new BadRequestException('Choose email or SMS sign-in.');
    const contact = normalize(channel, body.identifier);
    if (typeof body.code !== 'string' || !/^\d{6}$/.test(body.code)) throw new BadRequestException('Enter the 6-digit code.');
    const contactKey = hmac(`otp-contact:${channel}:${contact}`);
    const verifyKey = `otp:verify:${contactKey}`;
    const attempts = await incrementLimited(this.redis, verifyKey, 5, OTP_TTL_SECONDS);
    if (!attempts) { await this.redis.del(`otp:email:${contactKey}`); throw new UnauthorizedException('The code is invalid or expired. Request a new code.'); }

    if (channel === 'email') {
      const stored = await this.redis.get(`otp:email:${contactKey}`);
      const received = Buffer.from(hmac(`otp-code:${contactKey}:${body.code}`));
      const expected = stored ? Buffer.from(stored) : Buffer.alloc(received.length);
      if (!stored || received.length !== expected.length || !timingSafeEqual(received, expected)) throw new UnauthorizedException('The code is invalid or expired. Request a new code.');
      await this.redis.del(`otp:email:${contactKey}`, verifyKey);
    } else {
      const sid = process.env.TWILIO_ACCOUNT_SID;
      const token = process.env.TWILIO_AUTH_TOKEN;
      const service = process.env.TWILIO_VERIFY_SERVICE_SID;
      if (!sid || !token || !service) throw new ServiceUnavailableException('SMS OTP delivery is not configured.');
      const response = await fetch(`https://verify.twilio.com/v2/Services/${encodeURIComponent(service)}/VerificationCheck`, {
        method: 'POST',
        headers: { Authorization: `Basic ${Buffer.from(`${sid}:${token}`).toString('base64')}`, 'Content-Type': 'application/x-www-form-urlencoded' },
        body: new URLSearchParams({ To: contact, Code: body.code }),
        signal: AbortSignal.timeout(8_000),
      });
      const result = response.ok ? await response.json() as { status?: string } : undefined;
      if (result?.status !== 'approved') throw new UnauthorizedException('The code is invalid or expired. Request a new code.');
      await this.redis.del(verifyKey);
    }

    const user = await this.findUser(channel, contact);
    if (!user) throw new UnauthorizedException('The code is invalid or expired. Request a new code.');
    const secret = process.env.AUTH_JWT_SECRET!;
    const token = await new SignJWT({ tenantId: user.tenant_id })
      .setProtectedHeader({ alg: 'HS256', typ: 'JWT' })
      .setSubject(user.identity_subject)
      .setIssuer(process.env.AUTH_JWT_ISSUER ?? 'physiong-api')
      .setAudience(process.env.AUTH_JWT_AUDIENCE ?? 'physiong-api')
      .setIssuedAt()
      .setExpirationTime(`${SESSION_TTL_SECONDS}s`)
      .sign(new TextEncoder().encode(secret));
    return { accessToken: token, tokenType: 'Bearer', expiresIn: SESSION_TTL_SECONDS, tenantId: user.tenant_id, role: user.role };
  }
}
