import Link from "next/link";
import { redirect } from "next/navigation";
import { auth0, auth0Configured } from "@/lib/auth0";
import { isLocalDemoMode } from "@/lib/portal-mode";

const TENANT_CLAIM = "https://physiong.com/tenant_id";
const UUID_PATTERN = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

export async function PortalAuthBoundary({
  children,
  returnTo,
}: Readonly<{ children: React.ReactNode; returnTo: string }>) {
  if (isLocalDemoMode) return children;

  if (!auth0Configured || !auth0) {
    return <AccessState title="Portal sign-in is not configured" detail="Configure the Auth0 application, API audience, and secure session secret before enabling this portal." />;
  }

  const session = await auth0.getSession();
  if (!session) redirect(`/auth/login?returnTo=${encodeURIComponent(returnTo)}`);
  const tenantId = session.user[TENANT_CLAIM];
  if (typeof tenantId !== "string" || !UUID_PATTERN.test(tenantId)) {
    return <AccessState title="Tenant access is pending" detail="Your Auth0 account is signed in, but an administrator must assign an active PhysioNG tenant membership before you can use this portal." />;
  }

  return children;
}

export function AccessState({ title, detail }: { title: string; detail: string }) {
  return <main className="auth-access-state"><div className="auth-access-card"><span className="eyebrow">PhysioNG secure access</span><h1>{title}</h1><p>{detail}</p><Link className="button secondary" href="/">Back to PhysioNG</Link></div></main>;
}
