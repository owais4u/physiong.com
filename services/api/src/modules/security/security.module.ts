import { Global, Module } from '@nestjs/common';
import { TenantJwtGuard } from './tenant-jwt.guard';
import { DevTokenController } from './dev-token.controller';
import { RolesGuard } from './roles.guard';

@Global()
@Module({ controllers: [DevTokenController], providers: [TenantJwtGuard, RolesGuard], exports: [TenantJwtGuard, RolesGuard] })
export class SecurityModule {}
