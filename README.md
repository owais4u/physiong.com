# PhysioNG

**The complete digital operating system for physiotherapy and rehabilitation.**

PhysioNG is a multi-tenant SaaS platform for independent physiotherapists, clinics, rehabilitation centres, and hospitals. It targets India and international markets with configurable country settings and a responsive PWA-first experience.

## Product modules

- **ClinicNG:** clinic operations, appointments, staff, patients, and billing.
- **HospitalNG:** departments, OPD/IPD, rehabilitation units, and enterprise operations.
- **PatientNG:** patient portal, exercises, recovery tracking, and appointments.
- **AdminNG:** tenant, subscription, compliance, and support administration.
- **PhysioNG Intelligence:** AI-assisted documentation, analytics, and recovery insights.

These are product modules, not a requirement to launch separate apps. Start with one Next.js application and role-based layouts; split portals when product and team needs justify it.

## Technology direction

- Next.js, React, and TypeScript for the responsive web/PWA experience.
- NestJS for the domain-oriented core API; Python/FastAPI and Celery workers remain roadmap services.
- Celery and Redis for background jobs; PostgreSQL as the source of truth.
- WordPress for content and SEO; S3-compatible object storage for files.
- OpenTelemetry for logs, metrics, and traces.
- Modular monolith first; extract independently deployable services when justified.

## Local stack

Requirements: Node.js 22, pnpm 11, Docker Compose, and OpenSSL.

```bash
pnpm install --frozen-lockfile
pnpm saas:up
pnpm saas:status
```

The setup starts the Next.js portals, NestJS API, PostgreSQL, Redis, and WordPress/MariaDB CMS. Open the web portals at `http://localhost:3000` (`/clinic`, `/hospital`, `/patient`, `/admin`, and `/book`), API health at `http://localhost:4000/api/v1/health`, and use `.env.cms` for the CMS URL. Portal sign-in uses email or mobile OTP at `/login`; API delivery requires a configured Resend and/or Twilio Verify account.

Stop services with `pnpm saas:down`; named data volumes are preserved. More commands and details are in the [local development guide](docs/operations/local-development.md).

## Current product boundary

The Next.js portals are still demo previews and their forms still use browser localStorage. The API currently implements tenant-scoped organization/practitioner reads and patient, appointment, and encounter create/list routes. It is not yet connected to the portal UI. Local seed data identifies PhysioNG at CRIBS Hospital and Dr. Khushnoor Alam PT; it contains no real patient data. WordPress serves public editorial content and must never store patient records.

Production identity/login, tenant provisioning, portal-to-API integration, audit history, full clinical workflows, subscriptions, billing, hospital IPD, and several other domains remain to be completed. Review the [module catalog](docs/engineering/module-catalog.md) and [production readiness checklist](docs/operations/production-readiness.md) before using real records.

## Containerized portals

Run `pnpm portals:up` to start the web, clinic, hospital, patient and admin containers behind one local gateway. See the [portal container guide](docs/operations/portal-containers.md) for routes, configuration and lifecycle commands.

## CMS, database, and infrastructure

WordPress has its own MariaDB service and deployment configuration. PostgreSQL is the transactional application database; Redis is used for a short-lived cache and is ready for future jobs. Use `pnpm cms:backup`, `pnpm data:backup`, `pnpm data:k8s`, `pnpm deploy:k8s`, and `pnpm deploy:k8s:cms` for operations. See the [CMS guide](cms/wordpress/README.md), [PostgreSQL/Redis guide](docs/operations/data-services.md), and [Redis setup](infrastructure/redis/README.md).

Run `pnpm test:all` for code and configuration checks, or `pnpm deploy:local` to test and start the complete stack, then run live health and route checks. Production Vercel and Kubernetes release steps are in the [deployment guide](docs/operations/production-deployment.md). The [documentation index](docs/README.md) links architecture and operations material.

See the [project plan](PROJECT_PLAN.md), [MVP scope](MVP_README.md), [repository structure](REPOSITORY_STRUCTURE.md), [asset library](assets/README.md), [implementation blueprint](docs/product/implementation-blueprint.md), [C4 architecture diagrams](docs/architecture/physiong-c4-architecture.drawio), [system design diagram](docs/architecture/physiong-system-design.drawio), [High-Level Design](docs/architecture/high-level-design.md), and [Low-Level Design](docs/architecture/low-level-design.md).

## Delivery sequence

1. Foundation: monorepo, Docker, CI, PostgreSQL, Redis, NestJS, Next.js, CMS, and environment configuration.
2. SaaS core: production identity, tenant provisioning, membership, role administration, and subscriptions.
3. Clinic management: connect portal screens to patient, practitioner, appointment, and scheduling APIs.
4. Clinical management: assessments, diagnoses, signed notes, treatment plans, and exercise prescriptions.
5. Commercial and hospital operations: billing, payments, notifications, reporting, and IPD.

Build tenant isolation, identity, patient management, and the physiotherapy workflow before prioritizing AI features or complex hospital IPD functionality.

## Security and compliance

Tenant isolation, privacy, auditability, consent, secure file access, and data portability are architectural requirements. Assess applicable legal and regulatory obligations for each deployment and jurisdiction; this project does not claim regulatory certification.

## License

See [LICENSE](LICENSE).
