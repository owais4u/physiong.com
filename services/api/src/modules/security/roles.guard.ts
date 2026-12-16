import { CanActivate, ExecutionContext, ForbiddenException, Injectable, SetMetadata } from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import { TenantPrincipal } from './tenant-jwt.guard';

const ALLOWED_ROLES = 'physiong:allowed-roles';
export const Roles = (...roles: string[]) => SetMetadata(ALLOWED_ROLES, roles);

@Injectable()
export class RolesGuard implements CanActivate {
  constructor(private readonly reflector: Reflector) {}

  canActivate(context: ExecutionContext): boolean {
    const allowed = this.reflector.getAllAndOverride<string[]>(ALLOWED_ROLES, [context.getHandler(), context.getClass()]);
    if (!allowed?.length) return true;
    const principal = context.switchToHttp().getRequest<{ principal: TenantPrincipal }>().principal;
    if (!allowed.includes(principal.role)) throw new ForbiddenException('Your role does not have access to this operation.');
    return true;
  }
}
