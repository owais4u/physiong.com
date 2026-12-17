import { Body, Controller, Get, Inject, Post, UseGuards } from '@nestjs/common';
import { IsDateString, IsInt, IsString, IsUUID, Max, MaxLength, Min, MinLength } from 'class-validator';
import { randomUUID } from 'node:crypto';
import { Pool, QueryResultRow } from 'pg';
import { PG_POOL } from '../database/database.module';
import { withTenant } from '../database/tenant-query';
import { CurrentPrincipal, TenantPrincipal } from '../security/tenant-principal';
import { TenantJwtGuard } from '../security/tenant-jwt.guard';
import { Roles, RolesGuard } from '../security/roles.guard';

class CreateAppointmentDto {
  @IsUUID() patientId!: string;
  @IsString() @MinLength(1) @MaxLength(120) service!: string;
  @IsDateString() startsAt!: string;
  @IsInt() @Min(10) @Max(240) durationMinutes = 45;
}

type AppointmentRow = QueryResultRow & { id: string; patient_id: string; service: string; starts_at: Date; duration_minutes: number; status: string; created_at: Date };

@Controller('appointments')
@UseGuards(TenantJwtGuard, RolesGuard)
@Roles('tenant_admin', 'practitioner', 'front_desk')
export class AppointmentsController {
  constructor(@Inject(PG_POOL) private readonly pool: Pool) {}

  @Get()
  async list(@CurrentPrincipal() principal: TenantPrincipal) {
    const result = await withTenant<AppointmentRow>(this.pool, principal.tenantId, (client) =>
      client.query<AppointmentRow>('SELECT id, patient_id, service, starts_at, duration_minutes, status, created_at FROM app.appointments ORDER BY starts_at DESC LIMIT 200'),
      principal.sub,
    );
    return { data: result.rows };
  }

  @Post()
  async create(@CurrentPrincipal() principal: TenantPrincipal, @Body() body: CreateAppointmentDto) {
    const result = await withTenant<AppointmentRow>(this.pool, principal.tenantId, (client) =>
      client.query<AppointmentRow>(
        'INSERT INTO app.appointments (id, tenant_id, patient_id, service, starts_at, duration_minutes) VALUES ($1, $2, $3, $4, $5, $6) RETURNING id, patient_id, service, starts_at, duration_minutes, status, created_at',
        [randomUUID(), principal.tenantId, body.patientId, body.service.trim(), body.startsAt, body.durationMinutes],
      ),
      principal.sub,
    );
    return { data: result.rows[0] };
  }
}
