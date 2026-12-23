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

INSERT INTO app.users (id, identity_subject, email, display_name)
VALUES (
  '00000000-0000-4000-8000-000000000004',
  'physiong:00000000-0000-4000-8000-000000000004',
  'admin@physiong.local',
  'PhysioNG Local Administrator'
)
ON CONFLICT (id) DO NOTHING;

INSERT INTO app.tenant_memberships (tenant_id, user_id, role, status, activated_at)
VALUES (
  '00000000-0000-4000-8000-000000000001',
  '00000000-0000-4000-8000-000000000004',
  'tenant_admin',
  'active',
  now()
)
ON CONFLICT (tenant_id, user_id) DO NOTHING;

INSERT INTO app.branches (id, tenant_id, organization_id, name, slug, timezone, country_code, address)
VALUES (
  '00000000-0000-4000-8000-000000000005',
  '00000000-0000-4000-8000-000000000001',
  '00000000-0000-4000-8000-000000000002',
  'CRIBS Hospital · Jasola',
  'cribs-hospital-jasola',
  'Asia/Kolkata',
  'IN',
  '{"city":"New Delhi","area":"Jasola"}'::jsonb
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

UPDATE app.practitioners
SET branch_id = '00000000-0000-4000-8000-000000000005',
    user_id = '00000000-0000-4000-8000-000000000004'
WHERE id = '00000000-0000-4000-8000-000000000003';

-- Synthetic local test fixtures only. These are not real patients or clinical guidance.
INSERT INTO app.patients (id, tenant_id, display_name, phone, email, status)
VALUES
  ('00000000-0000-4000-8000-000000000101', '00000000-0000-4000-8000-000000000001', 'DEMO Patient Alpha', '+91-0000000101', 'patient-alpha@example.test', 'active'),
  ('00000000-0000-4000-8000-000000000102', '00000000-0000-4000-8000-000000000001', 'DEMO Patient Beta', '+91-0000000102', 'patient-beta@example.test', 'active'),
  ('00000000-0000-4000-8000-000000000103', '00000000-0000-4000-8000-000000000001', 'DEMO Patient Gamma', '+91-0000000103', 'patient-gamma@example.test', 'active')
ON CONFLICT (id) DO NOTHING;

INSERT INTO app.practitioner_availability (id, tenant_id, practitioner_id, branch_id, weekday, local_start, local_end)
VALUES
  ('00000000-0000-4000-8000-000000001401', '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000003', '00000000-0000-4000-8000-000000000005', 1, '09:00', '17:00'),
  ('00000000-0000-4000-8000-000000001402', '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000003', '00000000-0000-4000-8000-000000000005', 3, '09:00', '17:00'),
  ('00000000-0000-4000-8000-000000001403', '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000003', '00000000-0000-4000-8000-000000000005', 5, '09:00', '17:00')
ON CONFLICT (id) DO NOTHING;

INSERT INTO app.patient_consents (id, tenant_id, patient_id, consent_type, document_version, status, captured_by, method, metadata)
VALUES
  ('00000000-0000-4000-8000-000000000201', '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000101', 'treatment', 'demo-v1', 'granted', '00000000-0000-4000-8000-000000000004', 'web', '{"fixture":true}'::jsonb),
  ('00000000-0000-4000-8000-000000000202', '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000102', 'privacy_notice', 'demo-v1', 'granted', '00000000-0000-4000-8000-000000000004', 'in_person', '{"fixture":true}'::jsonb),
  ('00000000-0000-4000-8000-000000000203', '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000103', 'exercise_messaging', 'demo-v1', 'declined', '00000000-0000-4000-8000-000000000004', 'web', '{"fixture":true}'::jsonb)
ON CONFLICT (id) DO NOTHING;

INSERT INTO app.medical_histories (id, tenant_id, patient_id, history, recorded_by)
VALUES
  ('00000000-0000-4000-8000-000000000301', '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000101', '{"fixture":true,"note":"Synthetic test record; no medical history supplied."}'::jsonb, '00000000-0000-4000-8000-000000000004'),
  ('00000000-0000-4000-8000-000000000302', '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000102', '{"fixture":true,"note":"Synthetic test record; no medical history supplied."}'::jsonb, '00000000-0000-4000-8000-000000000004'),
  ('00000000-0000-4000-8000-000000000303', '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000103', '{"fixture":true,"note":"Synthetic test record; no medical history supplied."}'::jsonb, '00000000-0000-4000-8000-000000000004')
ON CONFLICT (id) DO NOTHING;

INSERT INTO app.appointments (id, tenant_id, patient_id, branch_id, practitioner_id, service, starts_at, duration_minutes, status)
VALUES
  ('00000000-0000-4000-8000-000000000401', '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000101', '00000000-0000-4000-8000-000000000005', '00000000-0000-4000-8000-000000000003', 'DEMO Initial consultation', now() - interval '1 day', 45, 'completed'),
  ('00000000-0000-4000-8000-000000000402', '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000102', '00000000-0000-4000-8000-000000000005', '00000000-0000-4000-8000-000000000003', 'DEMO Follow-up session', now() - interval '2 days', 45, 'completed'),
  ('00000000-0000-4000-8000-000000000403', '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000103', '00000000-0000-4000-8000-000000000005', '00000000-0000-4000-8000-000000000003', 'DEMO Rehabilitation review', now() - interval '3 days', 45, 'completed'),
  ('00000000-0000-4000-8000-000000000404', '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000101', '00000000-0000-4000-8000-000000000005', '00000000-0000-4000-8000-000000000003', 'DEMO Upcoming appointment', now() + interval '1 day', 45, 'scheduled')
ON CONFLICT (id) DO NOTHING;

INSERT INTO app.encounters (id, tenant_id, patient_id, appointment_id, presenting_concern, assessment, treatment, plan, created_by)
VALUES
  ('00000000-0000-4000-8000-000000000501', '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000101', '00000000-0000-4000-8000-000000000401', 'DEMO fixture: sample presenting concern.', 'Synthetic assessment placeholder; not a clinical finding.', 'No treatment recorded; sample data only.', 'Complete the demo workflow with a qualified clinician.', '00000000-0000-4000-8000-000000000004'),
  ('00000000-0000-4000-8000-000000000502', '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000102', '00000000-0000-4000-8000-000000000402', 'DEMO fixture: sample follow-up concern.', 'Synthetic assessment placeholder; not a clinical finding.', 'No treatment recorded; sample data only.', 'Complete the demo workflow with a qualified clinician.', '00000000-0000-4000-8000-000000000004'),
  ('00000000-0000-4000-8000-000000000503', '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000103', '00000000-0000-4000-8000-000000000403', 'DEMO fixture: sample mobility concern.', 'Synthetic assessment placeholder; not a clinical finding.', 'No treatment recorded; sample data only.', 'Complete the demo workflow with a qualified clinician.', '00000000-0000-4000-8000-000000000004')
ON CONFLICT (id) DO NOTHING;

INSERT INTO app.diagnoses (id, tenant_id, patient_id, encounter_id, code_system, code, description, primary_diagnosis, created_by)
VALUES
  ('00000000-0000-4000-8000-000000000601', '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000101', '00000000-0000-4000-8000-000000000501', 'DEMO', 'DEMO-001', 'Synthetic example diagnosis label', true, '00000000-0000-4000-8000-000000000004'),
  ('00000000-0000-4000-8000-000000000602', '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000102', '00000000-0000-4000-8000-000000000502', 'DEMO', 'DEMO-002', 'Synthetic example diagnosis label', true, '00000000-0000-4000-8000-000000000004')
ON CONFLICT (id) DO NOTHING;

INSERT INTO app.treatment_plans (id, tenant_id, patient_id, practitioner_id, title, goals, status, start_date, target_end_date, created_by)
VALUES
  ('00000000-0000-4000-8000-000000000701', '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000101', '00000000-0000-4000-8000-000000000003', 'DEMO Mobility plan', 'Synthetic placeholder goals for interface testing.', 'active', current_date, current_date + 28, '00000000-0000-4000-8000-000000000004'),
  ('00000000-0000-4000-8000-000000000702', '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000102', '00000000-0000-4000-8000-000000000003', 'DEMO Follow-up plan', 'Synthetic placeholder goals for interface testing.', 'draft', current_date, current_date + 14, '00000000-0000-4000-8000-000000000004')
ON CONFLICT (id) DO NOTHING;

INSERT INTO app.exercise_catalog (id, code, name, instructions, body_region, active)
VALUES
  ('00000000-0000-4000-8000-000000000801', 'DEMO-MOBILITY-01', 'DEMO Mobility exercise', 'Synthetic catalog fixture. Not a recommendation for patient care.', 'general', true),
  ('00000000-0000-4000-8000-000000000802', 'DEMO-BALANCE-01', 'DEMO Balance exercise', 'Synthetic catalog fixture. Not a recommendation for patient care.', 'general', true),
  ('00000000-0000-4000-8000-000000000803', 'DEMO-STRENGTH-01', 'DEMO Strength exercise', 'Synthetic catalog fixture. Not a recommendation for patient care.', 'general', true)
ON CONFLICT (id) DO NOTHING;

INSERT INTO app.exercise_prescriptions (id, tenant_id, treatment_plan_id, exercise_id, sets, repetitions, frequency_per_week, notes, prescribed_by)
VALUES
  ('00000000-0000-4000-8000-000000000901', '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000701', '00000000-0000-4000-8000-000000000801', 2, 8, 3, 'Synthetic fixture values; not a patient prescription.', '00000000-0000-4000-8000-000000000004'),
  ('00000000-0000-4000-8000-000000000902', '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000702', '00000000-0000-4000-8000-000000000802', 1, 5, 2, 'Synthetic fixture values; not a patient prescription.', '00000000-0000-4000-8000-000000000004')
ON CONFLICT (id) DO NOTHING;

INSERT INTO app.outcome_measurements (id, tenant_id, patient_id, treatment_plan_id, measure_code, score, score_unit, recorded_by, context)
VALUES
  ('00000000-0000-4000-8000-000000001001', '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000101', '00000000-0000-4000-8000-000000000701', 'DEMO_SCORE', 4, 'points', '00000000-0000-4000-8000-000000000004', '{"fixture":true,"scale":"demo-only"}'::jsonb),
  ('00000000-0000-4000-8000-000000001002', '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000102', '00000000-0000-4000-8000-000000000702', 'DEMO_SCORE', 6, 'points', '00000000-0000-4000-8000-000000000004', '{"fixture":true,"scale":"demo-only"}'::jsonb)
ON CONFLICT (id) DO NOTHING;

INSERT INTO app.invoices (id, tenant_id, patient_id, branch_id, invoice_number, currency, status, issued_at, due_at, created_by)
VALUES
  ('00000000-0000-4000-8000-000000001101', '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000101', '00000000-0000-4000-8000-000000000005', 'DEMO-INV-0001', 'INR', 'paid', now(), now() + interval '7 days', '00000000-0000-4000-8000-000000000004'),
  ('00000000-0000-4000-8000-000000001102', '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000102', '00000000-0000-4000-8000-000000000005', 'DEMO-INV-0002', 'INR', 'issued', now(), now() + interval '7 days', '00000000-0000-4000-8000-000000000004')
ON CONFLICT (id) DO NOTHING;

INSERT INTO app.invoice_items (id, tenant_id, invoice_id, description, quantity, unit_price, tax_rate)
VALUES
  ('00000000-0000-4000-8000-000000001201', '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000001101', 'DEMO consultation line', 1, 1000, 0),
  ('00000000-0000-4000-8000-000000001202', '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000001102', 'DEMO follow-up line', 2, 500, 0)
ON CONFLICT (id) DO NOTHING;

INSERT INTO app.payments (id, tenant_id, invoice_id, amount, currency, status, method, provider_reference, paid_at, recorded_by)
VALUES
  ('00000000-0000-4000-8000-000000001301', '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000001101', 1000, 'INR', 'succeeded', 'demo', 'DEMO-PAY-0001', now(), '00000000-0000-4000-8000-000000000004'),
  ('00000000-0000-4000-8000-000000001302', '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000001102', 250, 'INR', 'pending', 'demo', 'DEMO-PAY-0002', NULL, '00000000-0000-4000-8000-000000000004')
ON CONFLICT (id) DO NOTHING;
