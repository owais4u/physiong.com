import { Controller, Get, Inject, UseGuards } from '@nestjs/common';
import { Pool, QueryResultRow } from 'pg';
import { PG_POOL } from '../database/database.module';
import { withTenant } from '../database/tenant-query';
import { CacheService } from '../redis/cache.service';
import { CurrentPrincipal, TenantPrincipal } from '../security/tenant-principal';
import { TenantJwtGuard } from '../security/tenant-jwt.guard';
import { Roles, RolesGuard } from '../security/roles.guard';

type OrganizationRow = QueryResultRow & { id: string; name: string; slug: string; created_at: Date };

@Controller('organizations')
@UseGuards(TenantJwtGuard, RolesGuard)
@Roles('tenant_admin', 'practitioner', 'front_desk')
export class OrganizationsController {
  constructor(@Inject(PG_POOL) private readonly pool: Pool, private readonly cache: CacheService) {}

  @Get()
  async list(@CurrentPrincipal() principal: TenantPrincipal) {
    return this.cache.getOrSet(`tenant:${principal.tenantId}:organizations:v1`, 60, async () => {
      const result = await withTenant<OrganizationRow>(this.pool, principal.tenantId, (client) =>
        client.query<OrganizationRow>('SELECT id, name, slug, created_at FROM app.organizations ORDER BY name LIMIT 100'),
      );
      return { data: result.rows };
    });
  }
}
