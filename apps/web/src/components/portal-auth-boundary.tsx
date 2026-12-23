import Link from 'next/link';
import { cookies } from 'next/headers';
import { redirect } from 'next/navigation';
import { isLocalDemoMode } from '@/lib/portal-mode';

const SESSION_COOKIE = 'physiong_session';

async function getSession() {
  const token = (await cookies()).get(SESSION_COOKIE)?.value;
  const apiBase = process.env.API_INTERNAL_URL ?? process.env.API_BASE_URL;
  if (!token || !apiBase) return null;
  try {
    const root = apiBase.replace(/\/+$/, '').replace(/\/api\/v1$/i, '');
    const response = await fetch(`${root}/api/v1/auth/session`, {
      headers: { Authorization: `Bearer ${token}`, Accept: 'application/json' },
      cache: 'no-store',
      redirect: 'error',
      signal: AbortSignal.timeout(5_000),
    });
    return response.ok ? await response.json() as { tenantId: string; role: string } : null;
  } catch {
    return null;
  }
}

export async function PortalAuthBoundary({
  children,
  returnTo,
}: Readonly<{ children: React.ReactNode; returnTo: string }>) {
  if (isLocalDemoMode && process.env.VERCEL_ENV !== 'production') return children;
  if (!(await getSession())) redirect(`/login?returnTo=${encodeURIComponent(returnTo)}`);
  return children;
}

export function AccessState({ title, detail }: { title: string; detail: string }) {
  return <main className="auth-access-state"><div className="auth-access-card"><span className="eyebrow">PhysioNG secure access</span><h1>{title}</h1><p>{detail}</p><Link className="button secondary" href="/">Back to PhysioNG</Link></div></main>;
}
