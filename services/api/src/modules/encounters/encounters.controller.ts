import { Body, Controller, Get, Inject, NotFoundException, Post, UseGuards } from '@nestjs/common';
import { IsOptional, IsString, IsUUID, MaxLength, MinLength } from 'class-validator';
import { randomUUID } from 'node:crypto';
import { Pool, QueryResultRow } from 'pg';
import { PG_POOL } from '../database/database.module';
import { withTenant } from '../database/tenant-query';
import { CurrentPrincipal, TenantPrincipal } from '../security/tenant-principal';
import { TenantJwtGuard } from '../security/tenant-jwt.guard';
import { Roles, RolesGuard } from '../security/roles.guard';

class CreateEncounterDto {
  @IsUUID() patientId!: string;
  @IsOptional() @IsUUID() appointmentId?: string;
  @IsString() @MinLength(1) @MaxLength(4000) presentingConcern!: string;
  @IsOptional() @IsString() @MaxLength(8000) assessment?: string;
  @IsOptional() @IsString() @MaxLength(8000) treatment?: string;
  @IsOptional() @IsString() @MaxLength(8000) plan?: string;
}

type EncounterRow = QueryResultRow & { id: string; patient_id: string; appointment_id: string | null; patient_name?: string; presenting_concern: string; assessment: string; treatment: string; plan: string; created_by: string; created_at: Date };

@Controller('encounters')
@UseGuards(TenantJwtGuard, RolesGuard)
@Roles('tenant_admin', 'practitioner')
export class EncountersController {
  constructor(@Inject(PG_POOL) private readonly pool: Pool) {}

  @Get()
  async list(@CurrentPrincipal() principal: TenantPrincipal) {
    const result = await withTenant<EncounterRow>(this.pool, principal.tenantId, (client) =>
      client.query<EncounterRow>(`SELECT e.id, e.patient_id, e.appointment_id, p.display_name AS patient_name,
        e.presenting_concern, e.assessment, e.treatment, e.plan, e.created_by, e.created_at
        FROM app.encounters e JOIN app.patients p ON p.tenant_id = e.tenant_id AND p.id = e.patient_id
        ORDER BY e.created_at DESC LIMIT 200`),
      principal.sub,
    );
    return { data: result.rows };
  }

  @Post()
  async create(@CurrentPrincipal() principal: TenantPrincipal, @Body() body: CreateEncounterDto) {
    const result = await withTenant<EncounterRow>(this.pool, principal.tenantId, async (client) => {
      if (body.appointmentId) {
        const appointment = await client.query<{ id: string }>(
          `SELECT id FROM app.appointments
           WHERE id = $1 AND patient_id = $2 AND status IN ('scheduled', 'checked_in')
           FOR UPDATE`,
          [body.appointmentId, body.patientId],
        );
        if (!appointment.rows[0]) throw new NotFoundException('The appointment was not found for this patient or is no longer open.');
      }
      const encounter = await client.query<EncounterRow>(
        'INSERT INTO app.encounters (id, tenant_id, patient_id, appointment_id, presenting_concern, assessment, treatment, plan, created_by) VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9) RETURNING id, patient_id, appointment_id, presenting_concern, assessment, treatment, plan, created_by, created_at',
        [randomUUID(), principal.tenantId, body.patientId, body.appointmentId ?? null, body.presentingConcern.trim(), body.assessment?.trim() ?? '', body.treatment?.trim() ?? '', body.plan?.trim() ?? '', principal.sub],
      );
      if (body.appointmentId) {
        await client.query('UPDATE app.appointments SET status = \'completed\' WHERE id = $1', [body.appointmentId]);
      }
      return encounter;
    }, principal.sub);
    return { data: result.rows[0] };
  }
}
