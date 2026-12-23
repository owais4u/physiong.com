-- OTP sign-in fields. Contact values are only used for delivery and account lookup.
ALTER TABLE app.users ADD COLUMN IF NOT EXISTS phone_e164 text;
CREATE UNIQUE INDEX IF NOT EXISTS users_phone_e164_unique
  ON app.users (phone_e164) WHERE phone_e164 IS NOT NULL;

-- Use a stable internal subject; no provider or contact details are embedded.
UPDATE app.users SET identity_subject = 'physiong:' || id::text;

COMMENT ON COLUMN app.users.phone_e164 IS 'Verified mobile contact in E.164 format, for OTP sign-in';
