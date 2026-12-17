import { PortalAuthBoundary } from "@/components/portal-auth-boundary";

export default function AdminLayout({ children }: Readonly<{ children: React.ReactNode }>) {
  return <PortalAuthBoundary returnTo="/admin">{children}</PortalAuthBoundary>;
}
