# Schema map

The canonical schema is maintained by the ordered SQL files in `../migrations/`.

| Migration | Tables and changes |
| --- | --- |
| `0001_tenant_foundation.sql` | `tenants`, `organizations`, and initial RLS policies. |
| `0002_clinic_core.sql` | `patients`, `practitioners`, `appointments`, `encounters`, tenant-aware relations and RLS. |
| `0003_saas_clinical_operations.sql` | Users and memberships, branches, availability, consent and history, diagnoses, treatment plans, exercises, outcomes, billing, audit triggers, and timestamp maintenance. |

All tenant-owned relations live in PostgreSQL schema `app`. The public schema contains only the local migration ledger. WordPress content remains in the CMS's separate MariaDB database.

Use `pnpm db:migrate` for the local Docker database. Production migration design and operational controls are described in [`database/README.md`](../README.md) and [`data-services.md`](../../docs/operations/data-services.md).
