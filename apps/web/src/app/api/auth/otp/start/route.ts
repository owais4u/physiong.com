import { NextRequest, NextResponse } from 'next/server';

export const runtime = 'nodejs';
const noStore = { 'Cache-Control': 'no-store' };

export async function POST(request: NextRequest) {
  const origin = request.headers.get('origin');
  if (!origin || origin !== new URL(request.url).origin) return NextResponse.json({ error: 'Request origin could not be verified.' }, { status: 403, headers: noStore });
  if (Number(request.headers.get('content-length') ?? 0) > 4_096) return NextResponse.json({ error: 'Request body is too large.' }, { status: 413, headers: noStore });
  const apiBase = process.env.API_INTERNAL_URL ?? process.env.API_BASE_URL;
  if (!apiBase) return NextResponse.json({ error: 'OTP sign-in is not connected to the PhysioNG API yet.' }, { status: 503, headers: noStore });
  try {
    if (!request.headers.get('content-type')?.toLowerCase().includes('application/json')) return NextResponse.json({ error: 'JSON content is required.' }, { status: 415, headers: noStore });
    const rawBody = await request.text();
    if (new TextEncoder().encode(rawBody).byteLength > 4_096) return NextResponse.json({ error: 'Request body is too large.' }, { status: 413, headers: noStore });
    let body: { channel?: unknown; identifier?: unknown };
    try { body = JSON.parse(rawBody); } catch { return NextResponse.json({ error: 'A valid JSON body is required.' }, { status: 400, headers: noStore }); }
    const root = apiBase.replace(/\/+$/, '').replace(/\/api\/v1$/i, '');
    const upstream = await fetch(`${root}/api/v1/auth/otp/start`, {
      method: 'POST', headers: { 'Content-Type': 'application/json', Accept: 'application/json' },
      body: JSON.stringify({ channel: body.channel, identifier: body.identifier }),
      cache: 'no-store', redirect: 'error', signal: AbortSignal.timeout(10_000),
    });
    return NextResponse.json(await upstream.json(), { status: upstream.status, headers: noStore });
  } catch {
    return NextResponse.json({ error: 'Secure sign-in is temporarily unavailable.' }, { status: 502, headers: noStore });
  }
}
