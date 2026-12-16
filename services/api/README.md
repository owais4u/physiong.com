# PhysioNG API

NestJS modular monolith API for the first clinic workflow. The service connects to PostgreSQL and Redis and exposes `/api/v1/health`, `/api/v1/organizations`, `/api/v1/practitioners`, `/api/v1/patients`, `/api/v1/appointments`, and `/api/v1/encounters`.

## Local development

From the repository root, run `pnpm data:up`, then `pnpm api:dev`. The dev-only token endpoint is `GET http://localhost:4000/api/v1/dev/token` when `ALLOW_DEV_TOKENS=true`; use the returned short-lived bearer token for clinic endpoints. This endpoint returns HTTP 503 in production and should never be enabled on a public host.

## API conventions

- JSON inputs are validated with allowlisted DTO fields and server-side bounds.
- Clinic routes require signed HS256 bearer JWT claims for `sub`, `tenantId`, `role`, `iss`, `aud`, and `exp`; configure the issuer, audience, and secret in the runtime environment.
- Route role checks limit encounter access to tenant administrators and practitioners; front desk roles can use patient and appointment routes.
- Each database operation establishes `app.tenant_id` in a transaction. PostgreSQL RLS applies the same tenant boundary as defense in depth.
- Only organization and practitioner directory responses use Redis caching, with tenant-specific keys and a short TTL. Patient and clinical notes are not cached.
- The API does not implement a login, user invitation, MFA, identity-provider integration, billing, or full hospital IPD flow. Production requires a trusted identity provider or account system to issue the specified verified claims and manage tenant memberships.

## Modules

| Module | Current API capability | Next work |
| --- | --- | --- |
| Health | PostgreSQL and Redis readiness | Metrics and tracing |
| Organization | Tenant-filtered read | Branch and department management |
| Practitioner | Tenant-filtered directory read | Staff lifecycle, schedule, permissions |
| Patient | Tenant-scoped list and registration | Consent, contacts, history, export, retention |
| Appointment | Tenant-scoped list and booking | Availability, conflict detection, rescheduling |
| Encounter | Tenant-scoped list and clinical note create | Signature, amendments, audit events, templates |
| Identity / tenant | Signed token validation and local development token | Production login, invite, MFA, membership administration |
| Billing / exercises / inventory / subscriptions | Database/domain placeholders only | Implement after identity and core clinic acceptance |

The clinic endpoints are an MVP foundation. They are not a certified electronic medical record, and must not receive real patient data until identity, authorization, audit history, backups, retention, monitoring, incident handling, and jurisdiction-specific reviews are complete.

## Build and tests

```bash
pnpm --filter @physiong/api build
pnpm --filter @physiong/api test
```
