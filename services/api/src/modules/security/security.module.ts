import { Global, Module } from '@nestjs/common';
import { TenantJwtGuard } from './tenant-jwt.guard';
import { DevTokenController } from './dev-token.controller';
import { OtpAuthController } from './otp-auth.controller';
import { AuthSessionController } from './auth-session.controller';
import { RolesGuard } from './roles.guard';
import { DatabaseModule } from '../database/database.module';

@Global()
@Module({ imports: [DatabaseModule], controllers: [DevTokenController, OtpAuthController, AuthSessionController], providers: [TenantJwtGuard, RolesGuard], exports: [TenantJwtGuard, RolesGuard] })
export class SecurityModule {}
