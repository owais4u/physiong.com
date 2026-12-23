# Production readiness checklist

This checklist describes the work required before real clinical operations. The current deployable site is a demo, and the new API is an MVP backend foundation. Deployment files do not constitute clinical, privacy, or security certification.

## Required application work

- Production OTP delivery, tenant membership, invitations, privileged-user MFA, session revocation, and tested RBAC/resource permissions.
- Connect web portals to the API and remove demo localStorage flows before handling real records.
- Complete the required workflows, audit events, consent capture, amendments/signatures, data export and retention, and access history.
- Validate appointment availability/conflicts, time zones, financial calculations, country settings, and notification delivery.
- Add request rate limits, abuse controls, security event handling, error monitoring, traces, and operational alerts.
- Complete clinical safety and user acceptance review with the operating clinic.

## Required infrastructure work

- Review the [AWS Terraform foundation](../../infrastructure/terraform/README.md) and its plan before provisioning; no resources have been applied by the repository.
- Use managed PostgreSQL/Redis or a tested highly available deployment; the included one-replica database manifests are not HA.
- Configure TLS for service-to-service database/cache links where required, PostgreSQL connection limits, tested PITR, encrypted off-site backups, and a restore drill.
- Store runtime secrets in a managed secret provider; enable etcd encryption at rest and restrictive Kubernetes RBAC.
- Provide durable/private S3-compatible clinical-document storage with tenant-level authorization and malware scanning.
- Configure resource limits, autoscaling, alerting, log retention, capacity planning, dependency patching, vulnerability scanning, and incident response.
- Add a reviewed migration runner and backup gate before every schema deployment.

## Hosting and DNS

The existing web app can remain on Vercel. The API can be hosted separately on Kubernetes at `api.physiong.com`, requiring a DNS record to the chosen ingress. Configure TLS, ingress controller, cluster networking, and DNS. Point the WordPress CMS at a separate protected CMS host and managed MariaDB/media storage; do not expose its installer on the public website.

Never publish PostgreSQL, Redis, the Kubernetes dashboard, or internal admin endpoints directly to the internet. Verify every DNS and hosting change in the provider console before production cutover.

## Data protection and compliance

Complete jurisdiction-specific privacy, security, clinical governance, data residency, retention, breach-response, and vendor reviews. Assess applicable Indian, EU, US, and other requirements with qualified professionals. This repository makes no compliance certification claim.
