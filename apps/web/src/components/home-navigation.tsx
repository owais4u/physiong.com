"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import { House } from "lucide-react";

export function HomeNavigation() {
  const pathname = usePathname();
  if (pathname === "/") return null;

  return (
    <nav className="home-navigation" aria-label="Return to homepage">
      <div className="container">
        <Link className="home-return" href="/" prefetch={false}>
          <House size={18} aria-hidden="true" />
          Home
        </Link>
      </div>
    </nav>
  );
}
