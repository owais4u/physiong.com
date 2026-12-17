import { PortalAuthBoundary } from "@/components/portal-auth-boundary";

export default function HospitalLayout({ children }: Readonly<{ children: React.ReactNode }>) {
  return <PortalAuthBoundary returnTo="/hospital">{children}</PortalAuthBoundary>;
}
