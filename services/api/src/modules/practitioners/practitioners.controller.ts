import { Controller, Get, Inject, UseGuards } from '@nestjs/common';
import { Pool, QueryResultRow } from 'pg';
import { PG_POOL } from '../database/database.module';
import { withTenant } from '../database/tenant-query';
import { CacheService } from '../redis/cache.service';
import { CurrentPrincipal, TenantPrincipal } from '../security/tenant-principal';
import { TenantJwtGuard } from '../security/tenant-jwt.guard';
import { Roles, RolesGuard } from '../security/roles.guard';

type PractitionerRow = QueryResultRow & { id: string; organization_id: string; display_name: string; professional_title: string; specialties: string[]; active: boolean };

@Controller('practitioners')
@UseGuards(TenantJwtGuard, RolesGuard)
@Roles('tenant_admin', 'practitioner', 'front_desk')
export class PractitionersController {
  constructor(@Inject(PG_POOL) private readonly pool: Pool, private readonly cache: CacheService) {}

  @Get()
  async list(@CurrentPrincipal() principal: TenantPrincipal) {
    return this.cache.getOrSet(`tenant:${principal.tenantId}:practitioners:v1`, 60, async () => {
      const result = await withTenant<PractitionerRow>(this.pool, principal.tenantId, (client) =>
        client.query<PractitionerRow>('SELECT id, organization_id, display_name, professional_title, specialties, active FROM app.practitioners WHERE active = true ORDER BY display_name LIMIT 100'),
      );
      return { data: result.rows };
    });
  }
}
