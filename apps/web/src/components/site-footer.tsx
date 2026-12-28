import Image from "next/image";
import Link from "next/link";

const navigation = [
  {
    title: "Explore PhysioNG",
    links: [
      { href: "/", label: "Home" },
      { href: "/#care", label: "Our care" },
      { href: "/#doctor", label: "Meet the doctor" },
      { href: "/certification", label: "Certification" },
      { href: "/gallery", label: "Gallery" },
      { href: "/#visit", label: "Find us" },
      { href: "/book", label: "Book a visit" },
    ],
  },
  {
    title: "Portals",
    links: [
      { href: "/clinic", label: "Clinic workspace" },
      { href: "/hospital", label: "Hospital portal" },
      { href: "/patient", label: "Patient portal" },
      { href: "/admin", label: "Platform admin" },
      { href: "/lobby", label: "Portal lobby" },
      { href: "/login", label: "Sign in" },
    ],
  },
  {
    title: "Clinic workspace",
    links: [
      { href: "/clinic/patients", label: "Patients" },
      { href: "/clinic/patients/new", label: "Register patient" },
      { href: "/clinic/appointments", label: "Appointments" },
      { href: "/clinic/appointments/new", label: "Book a visit" },
      { href: "/clinic/encounters", label: "Clinical notes" },
      { href: "/clinic/encounters/new", label: "New clinical note" },
    ],
  },
];

export function SiteFooter() {
  return (
    <footer className="site-footer">
      <div className="container footer-grid">
        <a className="footer-operator" href="https://www.raushni.com/" target="_blank" rel="noreferrer" aria-label="Operated by Raushni-ESWT, visit raushni.com">
          <Image className="footer-operator-logo" src="/images/raushni-eswt-trust.png" alt="Raushni Educational and Social Welfare Trust logo" width={216} height={216} />
          <span className="footer-operator-copy"><span className="footer-operator-label">Operated By</span><span className="footer-link">Raushni-ESWT</span></span>
        </a>
        <nav className="footer-navigation" aria-label="Footer navigation">
          {navigation.map((group) => (
            <div className="footer-nav-column" key={group.title}>
              <h2>{group.title}</h2>
              <ul>
                {group.links.map((link) => <li key={link.href}><Link href={link.href} prefetch={false}>{link.label}</Link></li>)}
              </ul>
            </div>
          ))}
        </nav>
      </div>
    </footer>
  );
}
