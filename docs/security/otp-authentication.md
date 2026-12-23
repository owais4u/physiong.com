# PhysioNG email and mobile OTP authentication

PhysioNG uses a first-party one-time-password flow. The NestJS API validates one-time codes, checks active membership in the configured tenant, and issues an eight-hour HS256 bearer session. The Next.js web application keeps that token in a `Secure` (production), `HttpOnly`, `SameSite=Strict` cookie and proxies portal API requests server-side.

## Delivery providers

Configure either or both delivery methods on the API service:

| Variable | Purpose |
| --- | --- |
| `RESEND_API_KEY` | Server-only Resend key for email code delivery |
| `AUTH_EMAIL_FROM` | Verified sender address, for example `PhysioNG <auth@physiong.com>` |
| `TWILIO_ACCOUNT_SID` | Server-only Twilio account identifier |
| `TWILIO_AUTH_TOKEN` | Server-only Twilio credential |
| `TWILIO_VERIFY_SERVICE_SID` | Twilio Verify service used for SMS challenges |

Never put provider credentials in `NEXT_PUBLIC_*`, source control, browser JavaScript, or chat. Configure local secrets in ignored `.env.data`/`.env.saas` files and production secrets in the API host's secret manager. The OTP web client calls the API at `API_INTERNAL_URL` or `API_BASE_URL`; this must be an HTTPS address reachable from the web deployment. Vercel cannot reach a developer's `localhost` or a Docker-only API hostname.

## Required API settings

| Variable | Purpose |
| --- | --- |
| `AUTH_JWT_SECRET` | At least 32 random bytes, shared only by the API processes that issue/verify sessions |
| `AUTH_JWT_ISSUER` | Token issuer; default `physiong-api` |
| `AUTH_JWT_AUDIENCE` | Token audience; default `physiong-api` |
| `AUTH_DEFAULT_TENANT_ID` | Tenant UUID used for MVP login and membership lookup |

Generate a signing key with `openssl rand -hex 32`. Use a new value for the API session signer. Production API startup refuses a short/missing key, missing default tenant, or missing both delivery methods. The web app does not need the signing key.

## Database and account provisioning

Apply migration `0004_email_phone_otp_auth.sql`. Staff sign-in is restricted to an active user with an active membership under `AUTH_DEFAULT_TENANT_ID`. Email uses the existing `app.users.email`; SMS uses `app.users.phone_e164` in E.164 format (for example `+919876543210`). Populate and verify contacts through a trusted administrator onboarding workflow. Patient identities are not automatically linked by matching contact details; patient access needs an explicit patient-to-user authorization design before enabling the patient portal.

OTP sign-in does not create users, grant roles, or enroll arbitrary email/phone addresses. Existing account/contact possession plus an active tenant membership is required.

## Runtime protections

- Email codes expire after five minutes and are stored as HMAC digests in Redis. Configure the Twilio Verify service with a five-minute code lifetime; Twilio validates SMS codes.
- Code requests are capped per normalized contact and source IP; failed verification is limited to five attempts per challenge window.
- Start responses do not disclose whether a user account exists.
- Session JWTs expire after eight hours. The API verifies signature, issuer, audience, expiry, and active database membership on every protected request.
- Portal writes remain same-origin checked and pass through the server-only API proxy.
- Redis must be private to the application network and configured with an access credential in production.

## Local setup

1. Run `pnpm data:up`, then `pnpm db:migrate` to apply the OTP migration and local fixture.
2. Put delivery provider values in the ignored API environment file; local demo fixtures do not contain a deliverable email or mobile number.
3. Set `AUTH_DEFAULT_TENANT_ID` to the configured clinic tenant UUID and configure `API_INTERNAL_URL` for the web container (the Compose default is `http://api:4000`).
4. Run `pnpm saas:up` and open `http://localhost:3000/login`.

## Production setup

Deploy the API to a private HTTPS-capable service and configure the API variables in its secret manager. Set the web deployment's `API_INTERNAL_URL` to that API endpoint and configure `APP_BASE_URL=https://physiong.com`. Add only the public URL and API URL to Vercel; OTP signing and delivery secrets stay with the API. Deploy the API and its migration before enabling the web sign-in UI.

This implementation does not provide self-service registration, account recovery, patient-record linking, MFA, or tenant switching. SMS/email OTP is a possession check and does not by itself establish regulatory compliance or complete production security review.
