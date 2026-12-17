import { ClinicFrame } from "@/components/clinic-frame";
import { PortalAuthBoundary } from "@/components/portal-auth-boundary";

export default function ClinicLayout({ children }: Readonly<{ children: React.ReactNode }>) {
  return <PortalAuthBoundary returnTo="/clinic"><ClinicFrame>{children}</ClinicFrame></PortalAuthBoundary>;
}
