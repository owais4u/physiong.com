-- Tenant identity, clinic operations, clinical workflow, finance, and audit metadata.
-- This migration contains no demo-only records and is safe to reapply during bootstrap.

CREATE TABLE IF NOT EXISTS app.users (
  id uuid PRIMARY KEY,
  identity_subject text NOT NULL UNIQUE,
  email text NOT NULL,
  display_name text NOT NULL CHECK (length(trim(display_name)) BETWEEN 1 AND 160),
  active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE UNIQUE INDEX IF NOT EXISTS users_email_lower_unique ON app.users (lower(email));

CREATE TABLE IF NOT EXISTS app.tenant_memberships (
  tenant_id uuid NOT NULL REFERENCES app.tenants(id) ON DELETE CASCADE,
  user_id uuid NOT NULL REFERENCES app.users(id) ON DELETE RESTRICT,
  role text NOT NULL CHECK (role IN ('tenant_admin', 'practitioner', 'front_desk', 'billing', 'hospital_admin')),
  status text NOT NULL DEFAULT 'active' CHECK (status IN ('invited', 'active', 'suspended', 'revoked')),
  invited_at timestamptz,
  activated_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (tenant_id, user_id)
);
CREATE INDEX IF NOT EXISTS tenant_memberships_user_status_idx ON app.tenant_memberships (user_id, status);

CREATE TABLE IF NOT EXISTS app.branches (
  id uuid PRIMARY KEY,
  tenant_id uuid NOT NULL REFERENCES app.tenants(id) ON DELETE CASCADE,
  organization_id uuid NOT NULL,
  name text NOT NULL CHECK (length(trim(name)) BETWEEN 1 AND 160),
  slug text NOT NULL,
  timezone text NOT NULL DEFAULT 'Asia/Kolkata',
  country_code char(2),
  address jsonb NOT NULL DEFAULT '{}'::jsonb,
  active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT branches_tenant_slug_unique UNIQUE (tenant_id, slug),
  CONSTRAINT branches_tenant_id_unique UNIQUE (tenant_id, id),
  CONSTRAINT branches_organization_fk FOREIGN KEY (tenant_id, organization_id)
    REFERENCES app.organizations (tenant_id, id) ON DELETE RESTRICT
);
CREATE INDEX IF NOT EXISTS branches_tenant_active_idx ON app.branches (tenant_id, active);

ALTER TABLE app.practitioners ADD COLUMN IF NOT EXISTS branch_id uuid;
ALTER TABLE app.practitioners ADD COLUMN IF NOT EXISTS user_id uuid;
ALTER TABLE app.practitioners ADD COLUMN IF NOT EXISTS updated_at timestamptz NOT NULL DEFAULT now();
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'practitioners_branch_fk' AND conrelid = 'app.practitioners'::regclass) THEN
    ALTER TABLE app.practitioners ADD CONSTRAINT practitioners_branch_fk
      FOREIGN KEY (tenant_id, branch_id) REFERENCES app.branches (tenant_id, id) ON DELETE RESTRICT;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'practitioners_user_membership_fk' AND conrelid = 'app.practitioners'::regclass) THEN
    ALTER TABLE app.practitioners ADD CONSTRAINT practitioners_user_membership_fk
      FOREIGN KEY (tenant_id, user_id) REFERENCES app.tenant_memberships (tenant_id, user_id) ON DELETE SET NULL (user_id);
  END IF;
END $$;

ALTER TABLE app.appointments ADD COLUMN IF NOT EXISTS branch_id uuid;
ALTER TABLE app.appointments ADD COLUMN IF NOT EXISTS practitioner_id uuid;
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'appointments_branch_fk' AND conrelid = 'app.appointments'::regclass) THEN
    ALTER TABLE app.appointments ADD CONSTRAINT appointments_branch_fk
      FOREIGN KEY (tenant_id, branch_id) REFERENCES app.branches (tenant_id, id) ON DELETE RESTRICT;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'appointments_practitioner_fk' AND conrelid = 'app.appointments'::regclass) THEN
    ALTER TABLE app.appointments ADD CONSTRAINT appointments_practitioner_fk
      FOREIGN KEY (tenant_id, practitioner_id) REFERENCES app.practitioners (tenant_id, id) ON DELETE RESTRICT;
  END IF;
END $$;
CREATE INDEX IF NOT EXISTS appointments_tenant_practitioner_starts_idx
  ON app.appointments (tenant_id, practitioner_id, starts_at)
  WHERE practitioner_id IS NOT NULL AND status IN ('scheduled', 'checked_in');

CREATE TABLE IF NOT EXISTS app.practitioner_availability (
  id uuid PRIMARY KEY,
  tenant_id uuid NOT NULL REFERENCES app.tenants(id) ON DELETE CASCADE,
  practitioner_id uuid NOT NULL,
  branch_id uuid NOT NULL,
  weekday smallint NOT NULL CHECK (weekday BETWEEN 0 AND 6),
  local_start time NOT NULL,
  local_end time NOT NULL,
  valid_from date NOT NULL DEFAULT current_date,
  valid_until date,
  active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  CHECK (local_end > local_start),
  CHECK (valid_until IS NULL OR valid_until >= valid_from),
  UNIQUE (tenant_id, id),
  FOREIGN KEY (tenant_id, practitioner_id) REFERENCES app.practitioners (tenant_id, id) ON DELETE CASCADE,
  FOREIGN KEY (tenant_id, branch_id) REFERENCES app.branches (tenant_id, id) ON DELETE RESTRICT
);
CREATE INDEX IF NOT EXISTS practitioner_availability_lookup_idx
  ON app.practitioner_availability (tenant_id, practitioner_id, weekday, valid_from)
  WHERE active;

CREATE TABLE IF NOT EXISTS app.patient_consents (
  id uuid PRIMARY KEY,
  tenant_id uuid NOT NULL REFERENCES app.tenants(id) ON DELETE CASCADE,
  patient_id uuid NOT NULL,
  consent_type text NOT NULL CHECK (length(trim(consent_type)) BETWEEN 1 AND 80),
  document_version text NOT NULL,
  status text NOT NULL CHECK (status IN ('granted', 'declined', 'revoked')),
  captured_at timestamptz NOT NULL DEFAULT now(),
  captured_by uuid,
  method text NOT NULL DEFAULT 'in_person' CHECK (method IN ('in_person', 'web', 'mobile', 'imported')),
  metadata jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (tenant_id, id),
  FOREIGN KEY (tenant_id, patient_id) REFERENCES app.patients (tenant_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (tenant_id, captured_by) REFERENCES app.tenant_memberships (tenant_id, user_id) ON DELETE SET NULL (captured_by)
);
CREATE INDEX IF NOT EXISTS patient_consents_patient_date_idx
  ON app.patient_consents (tenant_id, patient_id, captured_at DESC);

CREATE TABLE IF NOT EXISTS app.medical_histories (
  id uuid PRIMARY KEY,
  tenant_id uuid NOT NULL REFERENCES app.tenants(id) ON DELETE CASCADE,
  patient_id uuid NOT NULL,
  history jsonb NOT NULL DEFAULT '{}'::jsonb,
  recorded_by uuid,
  recorded_at timestamptz NOT NULL DEFAULT now(),
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (tenant_id, id),
  FOREIGN KEY (tenant_id, patient_id) REFERENCES app.patients (tenant_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (tenant_id, recorded_by) REFERENCES app.tenant_memberships (tenant_id, user_id) ON DELETE SET NULL (recorded_by)
);
CREATE INDEX IF NOT EXISTS medical_histories_patient_date_idx
  ON app.medical_histories (tenant_id, patient_id, recorded_at DESC);

CREATE TABLE IF NOT EXISTS app.diagnoses (
  id uuid PRIMARY KEY,
  tenant_id uuid NOT NULL REFERENCES app.tenants(id) ON DELETE CASCADE,
  patient_id uuid NOT NULL,
  encounter_id uuid,
  code_system text,
  code text,
  description text NOT NULL CHECK (length(trim(description)) BETWEEN 1 AND 500),
  primary_diagnosis boolean NOT NULL DEFAULT false,
  diagnosed_at timestamptz NOT NULL DEFAULT now(),
  resolved_at timestamptz,
  created_by uuid,
  created_at timestamptz NOT NULL DEFAULT now(),
  CHECK (resolved_at IS NULL OR resolved_at >= diagnosed_at),
  UNIQUE (tenant_id, id),
  FOREIGN KEY (tenant_id, patient_id) REFERENCES app.patients (tenant_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (tenant_id, encounter_id) REFERENCES app.encounters (tenant_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (tenant_id, created_by) REFERENCES app.tenant_memberships (tenant_id, user_id) ON DELETE SET NULL (created_by)
);
CREATE INDEX IF NOT EXISTS diagnoses_patient_active_idx
  ON app.diagnoses (tenant_id, patient_id, diagnosed_at DESC) WHERE resolved_at IS NULL;

CREATE TABLE IF NOT EXISTS app.treatment_plans (
  id uuid PRIMARY KEY,
  tenant_id uuid NOT NULL REFERENCES app.tenants(id) ON DELETE CASCADE,
  patient_id uuid NOT NULL,
  practitioner_id uuid,
  title text NOT NULL CHECK (length(trim(title)) BETWEEN 1 AND 180),
  goals text NOT NULL DEFAULT '',
  status text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft', 'active', 'on_hold', 'completed', 'cancelled')),
  start_date date,
  target_end_date date,
  created_by uuid,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CHECK (target_end_date IS NULL OR start_date IS NULL OR target_end_date >= start_date),
  UNIQUE (tenant_id, id),
  FOREIGN KEY (tenant_id, patient_id) REFERENCES app.patients (tenant_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (tenant_id, practitioner_id) REFERENCES app.practitioners (tenant_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (tenant_id, created_by) REFERENCES app.tenant_memberships (tenant_id, user_id) ON DELETE SET NULL (created_by)
);
CREATE INDEX IF NOT EXISTS treatment_plans_patient_status_idx
  ON app.treatment_plans (tenant_id, patient_id, status, created_at DESC);

CREATE TABLE IF NOT EXISTS app.exercise_catalog (
  id uuid PRIMARY KEY,
  code text NOT NULL UNIQUE,
  name text NOT NULL,
  instructions text NOT NULL DEFAULT '',
  body_region text,
  active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS app.exercise_prescriptions (
  id uuid PRIMARY KEY,
  tenant_id uuid NOT NULL REFERENCES app.tenants(id) ON DELETE CASCADE,
  treatment_plan_id uuid NOT NULL,
  exercise_id uuid NOT NULL REFERENCES app.exercise_catalog(id) ON DELETE RESTRICT,
  sets smallint CHECK (sets BETWEEN 1 AND 30),
  repetitions smallint CHECK (repetitions BETWEEN 1 AND 500),
  frequency_per_week smallint CHECK (frequency_per_week BETWEEN 1 AND 21),
  notes text NOT NULL DEFAULT '',
  prescribed_by uuid,
  prescribed_at timestamptz NOT NULL DEFAULT now(),
  active boolean NOT NULL DEFAULT true,
  UNIQUE (tenant_id, id),
  FOREIGN KEY (tenant_id, treatment_plan_id) REFERENCES app.treatment_plans (tenant_id, id) ON DELETE CASCADE,
  FOREIGN KEY (tenant_id, prescribed_by) REFERENCES app.tenant_memberships (tenant_id, user_id) ON DELETE SET NULL (prescribed_by)
);
CREATE INDEX IF NOT EXISTS exercise_prescriptions_plan_idx
  ON app.exercise_prescriptions (tenant_id, treatment_plan_id, active);

CREATE TABLE IF NOT EXISTS app.outcome_measurements (
  id uuid PRIMARY KEY,
  tenant_id uuid NOT NULL REFERENCES app.tenants(id) ON DELETE CASCADE,
  patient_id uuid NOT NULL,
  treatment_plan_id uuid,
  measure_code text NOT NULL,
  score numeric(12, 3) NOT NULL,
  score_unit text,
  measured_at timestamptz NOT NULL DEFAULT now(),
  recorded_by uuid,
  context jsonb NOT NULL DEFAULT '{}'::jsonb,
  UNIQUE (tenant_id, id),
  FOREIGN KEY (tenant_id, patient_id) REFERENCES app.patients (tenant_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (tenant_id, treatment_plan_id) REFERENCES app.treatment_plans (tenant_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (tenant_id, recorded_by) REFERENCES app.tenant_memberships (tenant_id, user_id) ON DELETE SET NULL (recorded_by)
);
CREATE INDEX IF NOT EXISTS outcome_measurements_patient_date_idx
  ON app.outcome_measurements (tenant_id, patient_id, measure_code, measured_at DESC);

CREATE TABLE IF NOT EXISTS app.invoices (
  id uuid PRIMARY KEY,
  tenant_id uuid NOT NULL REFERENCES app.tenants(id) ON DELETE CASCADE,
  patient_id uuid NOT NULL,
  branch_id uuid,
  invoice_number text NOT NULL,
  currency char(3) NOT NULL,
  status text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft', 'issued', 'partially_paid', 'paid', 'void', 'refunded')),
  issued_at timestamptz,
  due_at timestamptz,
  created_by uuid,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (tenant_id, id),
  UNIQUE (tenant_id, invoice_number),
  FOREIGN KEY (tenant_id, patient_id) REFERENCES app.patients (tenant_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (tenant_id, branch_id) REFERENCES app.branches (tenant_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (tenant_id, created_by) REFERENCES app.tenant_memberships (tenant_id, user_id) ON DELETE SET NULL (created_by)
);
CREATE INDEX IF NOT EXISTS invoices_patient_created_idx ON app.invoices (tenant_id, patient_id, created_at DESC);

CREATE TABLE IF NOT EXISTS app.invoice_items (
  id uuid PRIMARY KEY,
  tenant_id uuid NOT NULL REFERENCES app.tenants(id) ON DELETE CASCADE,
  invoice_id uuid NOT NULL,
  description text NOT NULL CHECK (length(trim(description)) BETWEEN 1 AND 240),
  quantity numeric(10, 2) NOT NULL CHECK (quantity > 0),
  unit_price numeric(12, 2) NOT NULL CHECK (unit_price >= 0),
  tax_rate numeric(7, 4) NOT NULL DEFAULT 0 CHECK (tax_rate BETWEEN 0 AND 100),
  line_total numeric(14, 2) GENERATED ALWAYS AS (round(quantity * unit_price * (1 + tax_rate / 100), 2)) STORED,
  created_at timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (tenant_id, invoice_id) REFERENCES app.invoices (tenant_id, id) ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS invoice_items_invoice_idx ON app.invoice_items (tenant_id, invoice_id);

CREATE TABLE IF NOT EXISTS app.payments (
  id uuid PRIMARY KEY,
  tenant_id uuid NOT NULL REFERENCES app.tenants(id) ON DELETE CASCADE,
  invoice_id uuid NOT NULL,
  amount numeric(12, 2) NOT NULL CHECK (amount > 0),
  currency char(3) NOT NULL,
  status text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'succeeded', 'failed', 'refunded')),
  method text,
  provider_reference text,
  paid_at timestamptz,
  recorded_by uuid,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (tenant_id, id),
  FOREIGN KEY (tenant_id, invoice_id) REFERENCES app.invoices (tenant_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (tenant_id, recorded_by) REFERENCES app.tenant_memberships (tenant_id, user_id) ON DELETE SET NULL (recorded_by)
);
CREATE INDEX IF NOT EXISTS payments_invoice_status_idx ON app.payments (tenant_id, invoice_id, status);

CREATE TABLE IF NOT EXISTS app.clinical_audit_events (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  tenant_id uuid NOT NULL REFERENCES app.tenants(id) ON DELETE CASCADE,
  actor_user_id uuid,
  action text NOT NULL CHECK (action IN ('INSERT', 'UPDATE', 'DELETE')),
  entity_table text NOT NULL,
  entity_id uuid NOT NULL,
  occurred_at timestamptz NOT NULL DEFAULT now(),
  request_id text
);
CREATE INDEX IF NOT EXISTS clinical_audit_events_entity_idx
  ON app.clinical_audit_events (tenant_id, entity_table, entity_id, occurred_at DESC);
CREATE INDEX IF NOT EXISTS clinical_audit_events_actor_idx
  ON app.clinical_audit_events (tenant_id, actor_user_id, occurred_at DESC);

-- Every tenant-owned relation is isolated even if a query forgets its tenant predicate.
DO $$
DECLARE table_name text;
BEGIN
  FOREACH table_name IN ARRAY ARRAY[
    'tenant_memberships', 'branches', 'practitioner_availability', 'patient_consents',
    'medical_histories', 'diagnoses', 'treatment_plans', 'exercise_prescriptions',
    'outcome_measurements', 'invoices', 'invoice_items', 'payments', 'clinical_audit_events'
  ] LOOP
    EXECUTE format('ALTER TABLE app.%I ENABLE ROW LEVEL SECURITY', table_name);
    EXECUTE format('ALTER TABLE app.%I FORCE ROW LEVEL SECURITY', table_name);
    EXECUTE format('DROP POLICY IF EXISTS tenant_isolation ON app.%I', table_name);
    EXECUTE format(
      'CREATE POLICY tenant_isolation ON app.%I USING (tenant_id = nullif(current_setting(''app.tenant_id'', true), '''')::uuid) WITH CHECK (tenant_id = nullif(current_setting(''app.tenant_id'', true), '''')::uuid)',
      table_name
    );
  END LOOP;
END $$;

ALTER TABLE app.users ENABLE ROW LEVEL SECURITY;
ALTER TABLE app.users FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS user_membership_isolation ON app.users;
CREATE POLICY user_membership_isolation ON app.users
  USING (EXISTS (
    SELECT 1 FROM app.tenant_memberships membership
    WHERE membership.user_id = users.id
      AND membership.tenant_id = nullif(current_setting('app.tenant_id', true), '')::uuid
      AND membership.status = 'active'
  ));

-- Immutable, metadata-only events avoid duplicating clinical note contents into the audit log.
CREATE OR REPLACE FUNCTION app.audit_record_change() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE changed_row jsonb;
BEGIN
  IF TG_OP = 'DELETE' THEN
    changed_row := to_jsonb(OLD);
  ELSE
    changed_row := to_jsonb(NEW);
  END IF;
  INSERT INTO app.clinical_audit_events
    (tenant_id, actor_user_id, action, entity_table, entity_id, request_id)
  VALUES (
    (changed_row->>'tenant_id')::uuid,
    nullif(current_setting('app.user_id', true), '')::uuid,
    TG_OP,
    TG_TABLE_NAME,
    (changed_row->>'id')::uuid,
    nullif(current_setting('app.request_id', true), '')
  );
  IF TG_OP = 'DELETE' THEN RETURN OLD; END IF;
  RETURN NEW;
END $$;

DO $$
DECLARE table_name text;
BEGIN
  FOREACH table_name IN ARRAY ARRAY[
    'patients', 'appointments', 'encounters', 'patient_consents', 'medical_histories',
    'diagnoses', 'treatment_plans', 'exercise_prescriptions', 'outcome_measurements'
  ] LOOP
    EXECUTE format('DROP TRIGGER IF EXISTS clinical_audit_%I ON app.%I', table_name, table_name);
    EXECUTE format(
      'CREATE TRIGGER clinical_audit_%I AFTER INSERT OR UPDATE OR DELETE ON app.%I FOR EACH ROW EXECUTE FUNCTION app.audit_record_change()',
      table_name, table_name
    );
  END LOOP;
END $$;

CREATE OR REPLACE FUNCTION app.touch_updated_at() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  NEW.updated_at := now();
  RETURN NEW;
END $$;
DO $$
DECLARE table_name text;
BEGIN
  FOREACH table_name IN ARRAY ARRAY[
    'users', 'tenant_memberships', 'branches', 'practitioners', 'appointments',
    'patients', 'encounters', 'treatment_plans', 'invoices'
  ] LOOP
    EXECUTE format('DROP TRIGGER IF EXISTS touch_updated_at ON app.%I', table_name);
    EXECUTE format(
      'CREATE TRIGGER touch_updated_at BEFORE UPDATE ON app.%I FOR EACH ROW EXECUTE FUNCTION app.touch_updated_at()',
      table_name
    );
  END LOOP;
END $$;

GRANT SELECT ON app.users, app.tenant_memberships, app.exercise_catalog TO physiong_app;
GRANT SELECT, INSERT, UPDATE, DELETE ON
  app.branches, app.practitioner_availability, app.patient_consents, app.medical_histories,
  app.diagnoses, app.treatment_plans, app.exercise_prescriptions, app.outcome_measurements,
  app.invoices, app.invoice_items, app.payments TO physiong_app;
GRANT SELECT, INSERT ON app.clinical_audit_events TO physiong_app;
GRANT USAGE, SELECT ON SEQUENCE app.clinical_audit_events_id_seq TO physiong_app;

-- Audit is append-only for the application role.
REVOKE UPDATE, DELETE, TRUNCATE ON app.clinical_audit_events FROM physiong_app;
REVOKE UPDATE, DELETE ON app.users, app.tenant_memberships, app.exercise_catalog FROM physiong_app;
