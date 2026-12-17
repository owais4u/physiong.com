import { Body, ConflictException, Controller, Get, Inject, NotFoundException, Param, Patch, Post, UseGuards } from '@nestjs/common';
import { IsDateString, IsEmail, IsIn, IsInt, IsOptional, IsString, IsUUID, Max, MaxLength, Min, MinLength } from 'class-validator';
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

class BookAppointmentDto {
  @IsString() @MinLength(1) @MaxLength(120) displayName!: string;
  @IsString() @MinLength(5) @MaxLength(32) phone!: string;
  @IsOptional() @IsEmail() @MaxLength(254) email?: string;
  @IsString() @MinLength(1) @MaxLength(120) service!: string;
  @IsDateString() startsAt!: string;
  @IsOptional() @IsInt() @Min(10) @Max(240) durationMinutes = 45;
  @IsString() @MinLength(1) @MaxLength(40) consentVersion!: string;
}

class UpdateAppointmentStatusDto {
  @IsIn(['scheduled', 'checked_in', 'completed', 'cancelled', 'no_show']) status!: string;
}

type AppointmentRow = QueryResultRow & { id: string; patient_id: string; service: string; starts_at: Date; duration_minutes: number; status: string; created_at: Date; patient_name?: string; phone?: string };

@Controller('appointments')
@UseGuards(TenantJwtGuard, RolesGuard)
@Roles('tenant_admin', 'practitioner', 'front_desk')
export class AppointmentsController {
  constructor(@Inject(PG_POOL) private readonly pool: Pool) {}

  @Get()
  async list(@CurrentPrincipal() principal: TenantPrincipal) {
    const result = await withTenant<AppointmentRow>(this.pool, principal.tenantId, (client) =>
      client.query<AppointmentRow>(
        `SELECT a.id, a.patient_id, p.display_name AS patient_name, p.phone, a.service, a.starts_at,
                a.duration_minutes, a.status, a.created_at
         FROM app.appointments a JOIN app.patients p ON p.tenant_id = a.tenant_id AND p.id = a.patient_id
         ORDER BY a.starts_at DESC LIMIT 200`,
      ),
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

  @Post('bookings')
  @Roles('tenant_admin', 'practitioner', 'front_desk')
  async book(@CurrentPrincipal() principal: TenantPrincipal, @Body() body: BookAppointmentDto) {
    const result = await withTenant<AppointmentRow>(this.pool, principal.tenantId, async (client) => {
      const normalizedPhone = body.phone.replace(/\D/g, '');
      const existing = await client.query<{ id: string; display_name: string }>(
        `SELECT id, display_name FROM app.patients
         WHERE regexp_replace(phone, '[^0-9]', '', 'g') = $1
         ORDER BY created_at DESC LIMIT 1`,
        [normalizedPhone],
      );
      if (existing.rows[0] && existing.rows[0].display_name.trim().toLocaleLowerCase() !== body.displayName.trim().toLocaleLowerCase()) {
        throw new ConflictException('This phone number belongs to a patient with a different name. Open the patient record and book from there.');
      }
      const patientId = existing.rows[0]?.id ?? randomUUID();
      if (!existing.rows[0]) {
        await client.query(
          'INSERT INTO app.patients (id, tenant_id, display_name, phone, email) VALUES ($1, $2, $3, $4, $5)',
          [patientId, principal.tenantId, body.displayName.trim(), body.phone.trim(), body.email?.trim() || null],
        );
      }
      await client.query(
        `INSERT INTO app.patient_consents (id, tenant_id, patient_id, consent_type, document_version, status, captured_by, method)
         VALUES ($1, $2, $3, 'contact_for_booking', $4, 'granted', $5, 'web')`,
        [randomUUID(), principal.tenantId, patientId, body.consentVersion, principal.sub],
      );
      const practitioner = await client.query<{ id: string; branch_id: string | null }>(
        'SELECT id, branch_id FROM app.practitioners WHERE active = true ORDER BY display_name LIMIT 1',
      );
      if (!practitioner.rows[0]) throw new NotFoundException('No active practitioner is configured for this tenant.');
      const practitionerId = practitioner.rows[0].id;
      await client.query('SELECT pg_advisory_xact_lock(hashtextextended($1, 0))', [`${principal.tenantId}:${practitionerId}`]);
      const collision = await client.query<{ id: string }>(
        `SELECT id FROM app.appointments
         WHERE practitioner_id = $1 AND status IN ('scheduled', 'checked_in')
           AND tstzrange(starts_at, starts_at + duration_minutes * interval '1 minute', '[)')
             && tstzrange($2::timestamptz, $2::timestamptz + ($3::int * interval '1 minute'), '[)')
         LIMIT 1`,
        [practitionerId, body.startsAt, body.durationMinutes],
      );
      if (collision.rows[0]) throw new ConflictException('That practitioner already has an appointment during this time.');
      const inserted = await client.query<AppointmentRow>(
        `INSERT INTO app.appointments (id, tenant_id, patient_id, branch_id, practitioner_id, service, starts_at, duration_minutes)
         VALUES ($1, $2, $3, $4, $5, $6, $7, $8)
         RETURNING id, patient_id, service, starts_at, duration_minutes, status, created_at`,
        [randomUUID(), principal.tenantId, patientId, practitioner.rows[0].branch_id, practitionerId, body.service.trim(), body.startsAt, body.durationMinutes],
      );
      return inserted;
    }, principal.sub);
    return { data: result.rows[0] };
  }

  @Patch(':id/status')
  @Roles('tenant_admin', 'practitioner', 'front_desk')
  async updateStatus(
    @CurrentPrincipal() principal: TenantPrincipal,
    @Param('id') id: string,
    @Body() body: UpdateAppointmentStatusDto,
  ) {
    const result = await withTenant<AppointmentRow>(this.pool, principal.tenantId, (client) =>
      client.query<AppointmentRow>(
        `UPDATE app.appointments SET status = $3
         WHERE tenant_id = $1 AND id = $2
         RETURNING id, patient_id, service, starts_at, duration_minutes, status, created_at`,
        [principal.tenantId, id, body.status],
      ),
      principal.sub,
    );
    if (!result.rows[0]) throw new NotFoundException('Appointment was not found in this tenant.');
    return { data: result.rows[0] };
  }
}
