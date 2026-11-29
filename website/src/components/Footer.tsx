import Link from "next/link";
import type { Locale } from "@/content/types";
import { SITE } from "@/config/site";
import { getDict } from "@/i18n";
import { href } from "@/i18n/routes";
import { LangSwitch, type Alternates } from "./LangSwitch";
import { Mark } from "./Mark";

export function Footer({ locale, alternates }: { locale: Locale; alternates: Alternates }) {
  const t = getDict(locale);
  const cols = [
    {
      title: t.footer.product,
      links: [
        { label: t.nav.devices, href: href(locale, "devices") },
        { label: t.nav.drivers, href: href(locale, "drivers") },
        { label: t.nav.moldsign, href: href(locale, "moldsign") },
        { label: t.nav.opensource, href: href(locale, "opensource") },
        { label: "Windows", href: href(locale, "windows") },
        { label: "Linux", href: href(locale, "linux") },
      ],
    },
    {
      title: t.footer.help,
      links: [
        { label: t.nav.guides, href: href(locale, "guides") },
        { label: t.nav.troubleshooting, href: href(locale, "troubleshooting") },
        { label: t.nav.faq, href: href(locale, "faq") },
        { label: t.nav.signature, href: href(locale, "signature") },
      ],
    },
    {
      title: t.footer.legal,
      links: [
        { label: t.privacy.title, href: href(locale, "privacy") },
        { label: t.terms.title, href: href(locale, "terms") },
        { label: t.nav.security, href: href(locale, "security") },
      ],
    },
    {
      title: t.footer.contact,
      links: [
        { label: "GitHub", href: SITE.repo, external: true },
        { label: "Issues", href: SITE.issues, external: true },
        { label: SITE.org.email, href: `mailto:${SITE.org.email}`, external: true },
      ],
    },
  ];
  return (
    <footer className="site-footer">
      <span className="stitch-band" aria-hidden="true" />
      <div className="wrap">
        <div className="footer-top">
          <div className="footer-brand">
            <Link className="brand" href={href(locale, "home")} aria-label={t.nav.home}>
              <Mark className="brand-mark" />
              <span className="brand-name">Semna</span>
            </Link>
            <p>{t.footer.tagline}</p>
          </div>
          <div className="footer-cols">
            {cols.map((c) => (
              <div key={c.title}>
                <h2>{c.title}</h2>
                <ul>
                  {c.links.map((l) => (
                    <li key={l.href}>
                      {"external" in l && l.external ? (
                        <a href={l.href} rel={l.href.startsWith("http") ? "noopener" : undefined}>{l.label}</a>
                      ) : (
                        <Link href={l.href}>{l.label}</Link>
                      )}
                    </li>
                  ))}
                </ul>
              </div>
            ))}
          </div>
        </div>
        <div className="footer-bottom">
          <div className="footer-legal">
            <LangSwitch locale={locale} alternates={alternates} label={t.nav.language} />
            <p>{t.independence}</p>
            <p>© 2026 {SITE.org.legalName} {t.footer.rights}</p>
          </div>
          <a className="byteet" href={SITE.org.url} rel="noopener">
            <span>{t.footer.projectOf}</span>
            {/* eslint-disable-next-line @next/next/no-img-element */}
            <img src="/brand/byteet-light.svg" alt="Byteet" width={69} height={46} loading="lazy" />
          </a>
        </div>
      </div>
    </footer>
  );
}
