# Auth0 and portal access setup

This document configures staff sign-in for the initial clinic workflow. Production mode intentionally hides the patient, hospital and platform-admin previews until their separate identity and data boundaries are implemented.

## Auth0 application

Create a **Regular Web Application** for the PhysioNG Next.js site and an Auth0 **API** with identifier `https://api.physiong.com` (or another stable audience used consistently below). Use RS256 access tokens. The API validates issuer, audience, signature and expiry; it does not accept an Auth0 role claim as authorization.

Set the web application's values in Vercel or the server environment. Never put client secrets in `NEXT_PUBLIC_*` variables or commit them.

| Variable | Value |
| --- | --- |
| `AUTH0_DOMAIN` | Auth0 tenant domain, without `https://` |
| `AUTH0_CLIENT_ID` | Auth0 web application client ID |
| `AUTH0_CLIENT_SECRET` | Auth0 web application secret |
| `AUTH0_SECRET` | At least 32 random bytes, for example `openssl rand -hex 32` |
| `AUTH0_AUDIENCE` | API identifier, e.g. `https://api.physiong.com` |
| `APP_BASE_URL` | Canonical origin, e.g. `https://physiong.com` |
| `API_INTERNAL_URL` | Reachable API origin, e.g. `https://api.physiong.com` |
| `NEXT_PUBLIC_DEMO_MODE` | `false` for production builds |
| `NEXT_PUBLIC_PORTAL_DATA_MODE` | `api` for production builds |

For a local site, add `http://localhost:3000/auth/callback`, `http://localhost:3000/auth/logout`, and `http://localhost:3000` to the Auth0 application's allowed callback URLs, logout URLs, and web origins. For production, add the same paths at `https://physiong.com`. If using a separate Vercel preview domain, add that exact origin to the development Auth0 application rather than opening callback access to a wildcard.

The Next.js integration exposes `/auth/login`, `/auth/logout`, and `/auth/callback`. The BFF calls the Nest API at `/api/v1/<allowed-resource>` on `API_INTERNAL_URL`.

## Tenant claim

Create a Post Login Action that adds the selected tenant UUID as a namespaced ID-token and access-token claim. The value must come from trusted Auth0 `app_metadata`, managed only by an administrator or provisioning service:

```js
exports.onExecutePostLogin = async (event, api) => {
  const tenantId = event.user.app_metadata?.physiong_tenant_id;
  if (typeof tenantId === "string") {
    const claim = "https://physiong.com/tenant_id";
    api.idToken.setCustomClaim(claim, tenantId);
    api.accessToken.setCustomClaim(claim, tenantId);
  }
};
```

Do not derive this value from user-editable `user_metadata`, a URL parameter, or a client-supplied organization name. This first version assumes one selected tenant per staff sign-in. Multi-tenant switching needs a server-issued selection flow and is not implemented here.

## Link a staff identity to a tenant

After a staff member has been created in Auth0, provision the matching Auth0 `sub` and active membership in PostgreSQL. Use an audited administrative migration/provisioning process in real environments. Example for a pre-created tenant UUID:

```sql
BEGIN;
INSERT INTO app.users (id, identity_subject, email, display_name)
VALUES ('<internal-user-uuid>', '<auth0-subject>', '<verified-email>', '<staff-name>');

INSERT INTO app.tenant_memberships (tenant_id, user_id, role, status, activated_at)
VALUES ('<tenant-uuid>', '<internal-user-uuid>', 'tenant_admin', 'active', now());
COMMIT;
```

Supported tenant roles are `tenant_admin`, `practitioner`, `front_desk`, `billing`, and `hospital_admin`. The API resolves role from the active database membership on every request. Removing or suspending that membership blocks future API access. Do not provision a user from an unverified Auth0 email alone; verify the subject and email through the trusted onboarding process.

## API environment

Set these server-side values on the API deployment:

```text
AUTH0_ISSUER_BASE_URL=https://<your-auth0-domain>
AUTH0_AUDIENCE=https://api.physiong.com
ALLOW_DEV_TOKENS=false
NODE_ENV=production
```

The Kubernetes API ConfigMap contains placeholders that must be replaced with the real issuer and audience before applying the production overlay. The API also needs its existing database and Redis secrets.

## Release gate and current product limits

- Clinic staff pages use the Auth0 BFF and tenant-scoped API when demo mode is off.
- Public appointment requests remain disabled in production until public booking abuse controls and availability conflict protection are in place.
- Patient access remains disabled until a verified Auth0 subject can be linked to exactly that patient's record. Staff membership is not sufficient patient authorization.
- Hospital operations and platform administration remain disabled in production until their live data endpoints and distinct authorization policies exist.
- Billing, subscriptions, inventory, IPD, insurance, clinical audit workflows, signed notes, recovery tracking, and clinical AI are not complete production workflows in this MVP.
- Run the repository test suite after configuring Auth0 and the API. A successful local test run does not establish regulatory compliance or production readiness by itself.
