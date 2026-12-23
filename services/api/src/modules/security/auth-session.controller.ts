import { Controller, Get, Req, UseGuards } from '@nestjs/common';
import { TenantJwtGuard, RequestWithPrincipal } from './tenant-jwt.guard';

@Controller('auth/session')
export class AuthSessionController {
  @Get()
  @UseGuards(TenantJwtGuard)
  session(@Req() request: RequestWithPrincipal) {
    const principal = request.principal!;
    return { userId: principal.sub, tenantId: principal.tenantId, role: principal.role, expiresAt: principal.exp };
  }
}
