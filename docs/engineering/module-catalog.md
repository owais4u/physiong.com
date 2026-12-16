# Module catalog

This catalog distinguishes running components from roadmap folders. A folder or product name does not imply a finished or production-enabled capability.

## Applications and services

| Path | Status | Purpose |
| --- | --- | --- |
| `apps/web` | Running MVP demo | Next.js public site and clinic, hospital, patient, admin portal previews |
| `services/api` | Running backend foundation | NestJS modular monolith, tenant scoped clinic API |
| `cms/wordpress` | Running local headless CMS | Editorial content, not patient information |
| `services/intelligence` | Roadmap placeholder | FastAPI intelligence services |
| `services/workers` | Roadmap placeholder | Celery/background processing |
| `services/integrations` | Roadmap placeholder | External adapters |
| `packages/*` | Roadmap placeholders | Shared UI, contracts, auth, configuration, localization |

## Clinic API modules

The first working domains are database health, organizations, practitioners, patient registration/listing, appointment creation/listing, and encounter note creation/listing. The API enforces signed tenant claims, route roles, tenant-local transactions, and PostgreSQL RLS. Redis only caches organization and practitioner directory responses.

Additional backend domains remain planned: identity lifecycle and MFA, tenant onboarding, roles/permissions administration, subscriptions, branches, departments, assessments, diagnoses, treatment plans, exercise prescriptions, outcome measures, billing, payments, insurance, inventory, notifications, reports, audit, admissions, wards, beds, transfers, and integration events. Implement and test each before presenting its portal action as live.

## Portal routes

| Route | Portal | Current data behavior |
| --- | --- | --- |
| `/` and `/book` | Public web | Static content and browser-only demo request |
| `/clinic` | Clinic | Browser local storage sample workflow |
| `/hospital` | Hospital | Preview with illustrative sample data |
| `/patient` | Patient | Preview with illustrative sample data |
| `/admin` | SaaS administration | Preview with illustrative sample data |

The current frontend is not yet wired to the API and does not provide real sign-in. Keep the frontend data explicitly marked as demo content until the identity flow and API integration ship together.
