import { Body, Controller, Get, Inject, Post, UseGuards } from '@nestjs/common';
import { IsEmail, IsOptional, IsString, MaxLength, MinLength } from 'class-validator';
import { randomUUID } from 'node:crypto';
import { Pool, QueryResultRow } from 'pg';
import { PG_POOL } from '../database/database.module';
import { withTenant } from '../database/tenant-query';
import { CurrentPrincipal, TenantPrincipal } from '../security/tenant-principal';
import { TenantJwtGuard } from '../security/tenant-jwt.guard';
import { Roles, RolesGuard } from '../security/roles.guard';

class CreatePatientDto {
  @IsString() @MinLength(1) @MaxLength(120) displayName!: string;
  @IsString() @MinLength(5) @MaxLength(32) phone!: string;
  @IsOptional() @IsEmail() @MaxLength(254) email?: string;
  @IsOptional() @IsString() @MinLength(1) @MaxLength(40) consentType?: string;
  @IsOptional() @IsString() @MinLength(1) @MaxLength(40) consentVersion?: string;
}

type PatientRow = QueryResultRow & { id: string; display_name: string; phone: string; email: string | null; status: string; created_at: Date };

@Controller('patients')
@UseGuards(TenantJwtGuard, RolesGuard)
@Roles('tenant_admin', 'practitioner', 'front_desk')
export class PatientsController {
  constructor(@Inject(PG_POOL) private readonly pool: Pool) {}

  @Get()
  async list(@CurrentPrincipal() principal: TenantPrincipal) {
    const result = await withTenant<PatientRow>(this.pool, principal.tenantId, (client) =>
      client.query<PatientRow>('SELECT id, display_name, phone, email, status, created_at FROM app.patients ORDER BY created_at DESC LIMIT 200'),
      principal.sub,
    );
    return { data: result.rows };
  }

  @Post()
  async create(@CurrentPrincipal() principal: TenantPrincipal, @Body() body: CreatePatientDto) {
    const id = randomUUID();
    const result = await withTenant<PatientRow>(this.pool, principal.tenantId, async (client) => {
      const patient = await client.query<PatientRow>(
        'INSERT INTO app.patients (id, tenant_id, display_name, phone, email) VALUES ($1, $2, $3, $4, $5) RETURNING id, display_name, phone, email, status, created_at',
        [id, principal.tenantId, body.displayName.trim(), body.phone.trim(), body.email?.trim() || null],
      );
      if (body.consentVersion) {
        await client.query(
          `INSERT INTO app.patient_consents
             (id, tenant_id, patient_id, consent_type, document_version, status, captured_by, method)
           VALUES ($1, $2, $3, $4, $5, 'granted', $6, 'web')`,
          [randomUUID(), principal.tenantId, id, body.consentType ?? 'treatment', body.consentVersion, principal.sub],
        );
      }
      return patient;
    }, principal.sub);
    return { data: result.rows[0] };
  }
}
