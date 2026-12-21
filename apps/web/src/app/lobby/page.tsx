import Link from "next/link";
import { Icon } from "@/components/icon";

const workspaces = [
  { href: "/clinic", icon: "stethoscope" as const, title: "Clinic workspace", detail: "Appointments, patient directory and clinical notes." },
  { href: "/hospital", icon: "dashboard" as const, title: "Hospital workspace", detail: "Hospital operations and rehabilitation overview." },
  { href: "/patient", icon: "heart" as const, title: "Patient portal", detail: "Patient-facing recovery and appointment preview." },
  { href: "/admin", icon: "shield" as const, title: "Platform administration", detail: "Administrative workspace for the PhysioNG platform." },
];

export default function LobbyPage() {
  return (
    <main className="directory-page section">
      <div className="container">
        <span className="eyebrow">PhysioNG portal directory</span>
        <h1>Welcome to the lobby</h1>
        <p className="directory-intro">Choose a workspace to continue. Access to protected portals depends on account and role configuration.</p>
        <div className="lobby-grid">{workspaces.map((workspace) => <Link className="lobby-card" href={workspace.href} key={workspace.href}><span className="lobby-icon"><Icon name={workspace.icon} size={21} /></span><span><strong>{workspace.title}</strong><span>{workspace.detail}</span></span><Icon className="lobby-arrow" name="chevron" size={17} /></Link>)}</div>
      </div>
    </main>
  );
}
