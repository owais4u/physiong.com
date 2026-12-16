import { createParamDecorator, ExecutionContext } from '@nestjs/common';
import { TenantPrincipal } from './tenant-jwt.guard';
export type { TenantPrincipal } from './tenant-jwt.guard';

export const CurrentPrincipal = createParamDecorator((_data: unknown, context: ExecutionContext): TenantPrincipal =>
  (context.switchToHttp().getRequest<{ principal: TenantPrincipal }>()).principal,
);
