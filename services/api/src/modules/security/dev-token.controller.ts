import { Controller, Get, ServiceUnavailableException } from '@nestjs/common';
import { createDevelopmentToken } from './tenant-jwt.guard';

@Controller('dev')
export class DevTokenController {
  @Get('token')
  token() {
    if (process.env.NODE_ENV === 'production' || process.env.ALLOW_DEV_TOKENS !== 'true') {
      throw new ServiceUnavailableException('Development token endpoint is disabled.');
    }
    const secret = process.env.AUTH_JWT_SECRET;
    const tenantId = process.env.DEV_TENANT_ID;
    if (!secret || !tenantId) throw new ServiceUnavailableException('Configure the development token environment first.');
    return { accessToken: createDevelopmentToken('00000000-0000-4000-8000-000000000004', tenantId, 'tenant_admin', secret), tokenType: 'Bearer', expiresIn: 900 };
  }
}
