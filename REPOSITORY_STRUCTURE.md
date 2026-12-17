# PhysioNG Repository Structure

```text
physiong.com/
├── apps/
│   ├── web/                    # Next.js public site and portal previews
│   ├── clinic-portal/          # Future extraction boundary
│   ├── hospital-portal/        # Future extraction boundary
│   ├── patient-portal/         # Future extraction boundary/PWA
│   └── admin-portal/           # Future extraction boundary
├── services/
│   ├── api/                    # NestJS API foundation; clinic routes are limited MVP scope
│   │   └── src/
│   │       ├── modules/        # Business domains (patients, scheduling, billing...)
│   │       ├── common/
│   │       ├── database/
│   │       └── config/
│   ├── intelligence/           # Python/FastAPI services
│   ├── workers/                 # Celery workers
│   └── integrations/            # External system adapters
├── cms/
│   └── wordpress/               # WordPress configuration and custom plugins
├── packages/
│   ├── ui/                      # Shared design system
│   ├── contracts/               # API schemas and shared types
│   ├── auth/                    # Frontend authentication helpers
│   ├── config/                  # Shared configuration
│   └── i18n/                    # Translation resources
├── assets/
│   ├── logos/                   # Product and brand logos
│   ├── images/                  # Product imagery and illustrations
│   ├── banners/                 # Marketing and in-app banners
│   └── icons/                   # Custom icons and small graphics
├── database/
│   ├── migrations/             # Ordered PostgreSQL schema and tenant RLS
│   ├── seeds/                  # Local-only clinic, branch, and admin seed
│   ├── schemas/                # Data model map and table domains
│   ├── policies/               # PostgreSQL RLS and audit rules
│   └── README.md               # Migration, security, and data guidance
├── infrastructure/
│   ├── docker/
│   ├── kubernetes/             # Web, API, data, and CMS manifests
│   ├── terraform/
│   ├── monitoring/
│   └── environments/
├── docs/
│   ├── product/
│   ├── architecture/
│   ├── engineering/
│   ├── api/
│   ├── database/
│   ├── security/
│   └── operations/
├── tests/
│   ├── integration/
│   ├── e2e/
│   ├── performance/
│   └── security/
├── scripts/
│   ├── api/                    # API local development
│   ├── data/                   # PostgreSQL/Redis setup, backups, K8s setup
│   ├── saas/                   # Combined local stack lifecycle
│   ├── deploy/                 # Local and K8s release helpers
│   └── test/                   # Unit/config/live-stack gates
├── .github/workflows/
├── docker-compose.yml
├── pnpm-workspace.yaml
├── turbo.json
├── pyproject.toml
├── .env.example
├── .gitignore
├── CONTRIBUTING.md
├── LICENSE
├── PROJECT_PLAN.md
├── README.md
└── REPOSITORY_STRUCTURE.md
```

The repository mixes running MVP services with roadmap placeholders. The public web and portal UIs are demo-only; the API implements a limited clinic workflow and the portal is not yet integrated with it. See the [module catalog](docs/engineering/module-catalog.md), [local development guide](docs/operations/local-development.md), and [production readiness checklist](docs/operations/production-readiness.md) for exact status and release constraints.

See [assets/README.md](assets/README.md) for asset naming, format, and provenance guidance.

For domain responsibilities and technology ownership, see the [architecture guide](docs/architecture/repository-architecture.md).
