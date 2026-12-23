'use client';

import { FormEvent, useState } from 'react';

type Channel = 'sms' | 'email';

export function OtpSignIn({ returnTo }: { returnTo: string }) {
  const [channel, setChannel] = useState<Channel>('sms');
  const [identifier, setIdentifier] = useState('');
  const [code, setCode] = useState('');
  const [sent, setSent] = useState(false);
  const [busy, setBusy] = useState(false);
  const [message, setMessage] = useState('');
  const [error, setError] = useState('');

  async function start(event: FormEvent) {
    event.preventDefault(); setBusy(true); setError(''); setMessage('');
    try {
      const response = await fetch('/api/auth/otp/start', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ channel, identifier }) });
      const payload = await response.json();
      if (!response.ok) throw new Error(payload.error ?? 'Could not send a sign-in code.');
      setSent(true); setMessage(payload.message ?? 'If this account is eligible, a code has been sent.');
    } catch (reason) { setError(reason instanceof Error ? reason.message : 'Could not send a sign-in code.'); }
    finally { setBusy(false); }
  }

  async function verify(event: FormEvent) {
    event.preventDefault(); setBusy(true); setError(''); setMessage('');
    try {
      const response = await fetch('/api/auth/otp/verify', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ channel, identifier, code }) });
      const payload = await response.json();
      if (!response.ok) throw new Error(payload.error ?? 'The code could not be verified.');
      window.location.assign(returnTo);
    } catch (reason) { setError(reason instanceof Error ? reason.message : 'The code could not be verified.'); }
    finally { setBusy(false); }
  }

  return <div className="auth-access-card otp-card">
    <span className="eyebrow">PhysioNG secure access</span>
    <h1>Sign in to your portal</h1>
    <p>Use the mobile number or email address registered with your PhysioNG clinic.</p>
    <div className="otp-channel" role="group" aria-label="Choose one-time code delivery">
      <button type="button" className={channel === 'sms' ? 'selected' : ''} onClick={() => { setChannel('sms'); setSent(false); }}>Mobile + SMS code</button>
      <button type="button" className={channel === 'email' ? 'selected' : ''} onClick={() => { setChannel('email'); setSent(false); }}>Email code</button>
    </div>
    {!sent ? <form onSubmit={start} className="otp-form">
      <label htmlFor="otp-identifier">{channel === 'sms' ? 'Mobile number with country code' : 'Email address'}</label>
      <input id="otp-identifier" autoComplete={channel === 'sms' ? 'tel' : 'email'} type={channel === 'sms' ? 'tel' : 'email'} inputMode={channel === 'sms' ? 'tel' : 'email'} placeholder={channel === 'sms' ? '+919876543210' : 'name@example.com'} value={identifier} onChange={(event) => setIdentifier(event.target.value)} required />
      <button className="button otp-submit" type="submit" disabled={busy}>{busy ? 'Sending code…' : 'Send one-time code'}</button>
    </form> : <form onSubmit={verify} className="otp-form">
      <label htmlFor="otp-code">6-digit code</label>
      <input id="otp-code" autoComplete="one-time-code" inputMode="numeric" pattern="[0-9]{6}" maxLength={6} placeholder="000000" value={code} onChange={(event) => setCode(event.target.value.replace(/\D/g, '').slice(0, 6))} required />
      <button className="button otp-submit" type="submit" disabled={busy || code.length !== 6}>{busy ? 'Verifying…' : 'Verify and continue'}</button>
      <button className="otp-resend" type="button" disabled={busy} onClick={() => { setSent(false); setCode(''); setMessage(''); }}>Use a different number or resend</button>
    </form>}
    {message && <p className="otp-message" role="status">{message}</p>}
    {error && <p className="form-error" role="alert">{error}</p>}
  </div>;
}
