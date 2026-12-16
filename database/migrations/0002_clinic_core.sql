-- Core clinic records. Keep clinical and identity access behind authenticated APIs.
CREATE TABLE IF NOT EXISTS app.patients (
  id uuid PRIMARY KEY,
  tenant_id uuid NOT NULL REFERENCES app.tenants(id) ON DELETE CASCADE,
  display_name text NOT NULL CHECK (length(trim(display_name)) BETWEEN 1 AND 120),
  phone text NOT NULL CHECK (length(phone) BETWEEN 5 AND 32),
  email text,
  status text NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'inactive')),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (tenant_id, id)
);

CREATE TABLE IF NOT EXISTS app.appointments (
  id uuid PRIMARY KEY,
  tenant_id uuid NOT NULL REFERENCES app.tenants(id) ON DELETE CASCADE,
  patient_id uuid NOT NULL,
  service text NOT NULL CHECK (length(trim(service)) BETWEEN 1 AND 120),
  starts_at timestamptz NOT NULL,
  duration_minutes integer NOT NULL DEFAULT 45 CHECK (duration_minutes BETWEEN 10 AND 240),
  status text NOT NULL DEFAULT 'scheduled' CHECK (status IN ('scheduled', 'checked_in', 'completed', 'cancelled', 'no_show')),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (tenant_id, patient_id) REFERENCES app.patients(tenant_id, id) ON DELETE RESTRICT,
  UNIQUE (tenant_id, id)
);

CREATE TABLE IF NOT EXISTS app.encounters (
  id uuid PRIMARY KEY,
  tenant_id uuid NOT NULL REFERENCES app.tenants(id) ON DELETE CASCADE,
  patient_id uuid NOT NULL,
  appointment_id uuid,
  presenting_concern text NOT NULL CHECK (length(trim(presenting_concern)) BETWEEN 1 AND 4000),
  assessment text NOT NULL DEFAULT '',
  treatment text NOT NULL DEFAULT '',
  plan text NOT NULL DEFAULT '',
  created_by uuid NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (tenant_id, patient_id) REFERENCES app.patients(tenant_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (tenant_id, appointment_id) REFERENCES app.appointments(tenant_id, id) ON DELETE RESTRICT,
  UNIQUE (tenant_id, id)
);

CREATE TABLE IF NOT EXISTS app.practitioners (
  id uuid PRIMARY KEY,
  tenant_id uuid NOT NULL REFERENCES app.tenants(id) ON DELETE CASCADE,
  organization_id uuid NOT NULL,
  display_name text NOT NULL CHECK (length(trim(display_name)) BETWEEN 1 AND 120),
  professional_title text NOT NULL DEFAULT '',
  specialties text[] NOT NULL DEFAULT '{}',
  active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (tenant_id, organization_id) REFERENCES app.organizations(tenant_id, id) ON DELETE RESTRICT,
  UNIQUE (tenant_id, id)
);

CREATE INDEX IF NOT EXISTS patients_tenant_created_idx ON app.patients (tenant_id, created_at DESC);
CREATE INDEX IF NOT EXISTS appointments_tenant_starts_idx ON app.appointments (tenant_id, starts_at);
CREATE INDEX IF NOT EXISTS encounters_tenant_patient_created_idx ON app.encounters (tenant_id, patient_id, created_at DESC);

DO $$
DECLARE table_name text;
BEGIN
  FOREACH table_name IN ARRAY ARRAY['patients', 'appointments', 'encounters', 'practitioners'] LOOP
    EXECUTE format('ALTER TABLE app.%I ENABLE ROW LEVEL SECURITY', table_name);
    EXECUTE format('ALTER TABLE app.%I FORCE ROW LEVEL SECURITY', table_name);
    EXECUTE format('DROP POLICY IF EXISTS tenant_isolation ON app.%I', table_name);
    EXECUTE format(
      'CREATE POLICY tenant_isolation ON app.%I USING (tenant_id = nullif(current_setting(''app.tenant_id'', true), '''')::uuid) WITH CHECK (tenant_id = nullif(current_setting(''app.tenant_id'', true), '''')::uuid)',
      table_name
    );
  END LOOP;
END $$;

GRANT SELECT, INSERT, UPDATE, DELETE ON app.patients, app.appointments, app.encounters TO physiong_app;
GRANT SELECT, INSERT, UPDATE, DELETE ON app.practitioners TO physiong_app;
