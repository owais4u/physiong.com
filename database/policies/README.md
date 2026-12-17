# Database policy notes

## Row-level security

Tenant-owned tables use a policy equivalent to:

```sql
USING (tenant_id = nullif(current_setting('app.tenant_id', true), '')::uuid)
WITH CHECK (tenant_id = nullif(current_setting('app.tenant_id', true), '')::uuid)
```

`FORCE ROW LEVEL SECURITY` also applies policies to table owners. The runtime role must not be a superuser or own protected tables. Without an authenticated tenant context, tenant reads return no rows and tenant writes are rejected.

The global `app.users` table has a membership-based policy: a profile is visible only when it has an active membership for the current tenant. `app.exercise_catalog` is shared reference data and read-only for the runtime role.

## Audit

Triggers append a metadata-only row to `app.clinical_audit_events` when selected clinical records are inserted, updated, or deleted. The actor is read from the transaction-local `app.user_id` setting. Keep tenant and actor context transaction-local; never use session-persistent settings with pooled database connections.

## Review checklist for new tenant tables

- Include a non-null `tenant_id` foreign key to `app.tenants`.
- Add `UNIQUE (tenant_id, id)` if another tenant-owned table will reference it.
- Use composite tenant-aware foreign keys for every relationship between tenant-owned records.
- Enable and force RLS; include the table in the policy setup in its migration.
- Grant only the operations needed by the API runtime role.
- Add tenant-first indexes for the actual list, lookup, and sort paths.
- Add audit triggers when the record contains clinical, consent, or other regulated data.
- Check cascade behavior, retention, export, and deletion requirements before release.
