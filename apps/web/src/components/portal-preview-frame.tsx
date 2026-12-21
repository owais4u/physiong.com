/* eslint-disable @next/next/no-html-link-for-pages -- Portal navigation crosses application containers. */
import Image from "next/image";

const portals = [
  { href: "/clinic", label: "Clinic" },
  { href: "/hospital", label: "Hospital" },
  { href: "/patient", label: "Patient" },
  { href: "/admin", label: "Platform admin" },
];

export function PortalPreviewFrame({
  title,
  eyebrow,
  children,
}: Readonly<{ title: string; eyebrow: string; children: React.ReactNode }>) {
  return <main className="preview-portal">
    <header className="preview-portal-header">
      <a href="/" className="brand">
        <Image className="preview-portal-logo" src="/images/physiong-logo.svg" alt="PhysioNG logo" width={192} height={192} priority />
        <span className="brand-copy"><span className="brand-name">PhysioNG</span><span className="brand-caption">Physiotherapy</span><span className="brand-caption">NextGeneration</span></span>
      </a>
      <nav className="preview-portal-nav" aria-label="Portal previews">
        {portals.map((portal) => <a key={portal.href} href={portal.href} aria-current={portal.label === title ? "page" : undefined}>{portal.label}</a>)}
      </nav>
    </header>
    <div className="preview-portal-content">
      <div className="preview-warning"><strong>Demonstration only.</strong><span>Sample information only. No user accounts, real patient records, or hospital systems are connected.</span></div>
      {children}
    </div>
  </main>;
}
