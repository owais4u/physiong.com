import { NextRequest, NextResponse } from 'next/server';

export async function POST(request: NextRequest) {
  const origin = request.headers.get('origin');
  if (!origin || origin !== new URL(request.url).origin) return NextResponse.json({ error: 'Request origin could not be verified.' }, { status: 403, headers: { 'Cache-Control': 'no-store' } });
  const response = NextResponse.json({ signedOut: true }, { headers: { 'Cache-Control': 'no-store' } });
  response.cookies.set('physiong_session', '', { httpOnly: true, secure: process.env.NODE_ENV === 'production', sameSite: 'strict', path: '/', maxAge: 0 });
  return response;
}
