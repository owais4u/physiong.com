import Image from "next/image";
import Link from "next/link";
import { Icon } from "@/components/icon";

export function SiteFooter() {
  return (
    <footer className="site-footer">
      <div className="container footer-row">
        <a className="footer-operator" href="https://www.raushni.com/" target="_blank" rel="noreferrer" aria-label="Operated by Raushni-ESWT; visit raushni.com">
          <Image className="footer-operator-logo" src="/images/raushni-eswt-trust.png" alt="Raushni Educational and Social Welfare Trust logo" width={216} height={216} />
          <span className="footer-operator-copy"><span className="footer-operator-label">Operated By</span><span className="footer-link">Raushni-ESWT</span></span>
        </a>
        <p>Care and content provided by the clinic. Demo only; not a live booking or medical record system. Photos are illustrative stock imagery.</p>
        <Link className="footer-link" href="/clinic">Clinic workspace <Icon name="arrow" size={13} /></Link>
      </div>
    </footer>
  );
}
