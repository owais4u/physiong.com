-- Local demo tenant only. Do not use this seed for production data.
INSERT INTO app.tenants (id, name, slug, country_code, default_currency)
VALUES ('00000000-0000-4000-8000-000000000001', 'PhysioNG', 'physiong-cribs-hospital', 'IN', 'INR')
ON CONFLICT (id) DO NOTHING;

INSERT INTO app.organizations (id, tenant_id, name, slug)
VALUES (
  '00000000-0000-4000-8000-000000000002',
  '00000000-0000-4000-8000-000000000001',
  'PhysioNG at CRIBS Hospital',
  'physiong-cribs-hospital'
)
ON CONFLICT (id) DO NOTHING;

INSERT INTO app.practitioners (id, tenant_id, organization_id, display_name, professional_title, specialties)
VALUES (
  '00000000-0000-4000-8000-000000000003',
  '00000000-0000-4000-8000-000000000001',
  '00000000-0000-4000-8000-000000000002',
  'Dr. Khushnoor Alam PT',
  'Senior Physiotherapist · HOD Physiotherapy',
  ARRAY['Musculoskeletal physiotherapy', 'Manual therapy', 'Chiropractic adjustment', 'Sports injury rehabilitation']
)
ON CONFLICT (id) DO NOTHING;
