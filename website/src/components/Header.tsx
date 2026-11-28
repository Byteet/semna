import Link from "next/link";
import type { Locale } from "@/content/types";
import { SITE } from "@/config/site";
import { getDict } from "@/i18n";
import { href, type PageKey } from "@/i18n/routes";
import { GithubIcon } from "./icons";
import { LangSwitch, type Alternates } from "./LangSwitch";
import { Mark } from "./Mark";
import { MobileMenu } from "./MobileMenu";

export const NAV_KEYS: PageKey[] = ["guides", "devices", "drivers", "troubleshooting", "faq"];

export function Header({ locale, alternates, current }: { locale: Locale; alternates: Alternates; current?: PageKey }) {
  const t = getDict(locale);
  const items = NAV_KEYS.map((k) => ({ key: k, href: href(locale, k), label: t.nav[k as keyof typeof t.nav] as string }));
  return (
    <header className="site-header" data-qa-allow="overlap">
      <div className="wrap bar">
        <Link className="brand" href={href(locale, "home")} aria-label={t.nav.home}>
          <Mark className="brand-mark" animated />
          <span className="brand-name">Semna</span>
        </Link>
        <nav className="primary-nav" aria-label={t.nav.menu}>
          <ul>
            {items.map((i) => (
              <li key={i.key}>
                <Link className="nav-link" href={i.href} aria-current={current === i.key ? "page" : undefined}>
                  {i.label}
                </Link>
              </li>
            ))}
          </ul>
        </nav>
        <div className="header-tools">
          <LangSwitch locale={locale} alternates={alternates} label={t.nav.language} />
          <a className="icon-link" href={SITE.repo} aria-label="GitHub" rel="noopener">
            <GithubIcon />
          </a>
          <Link className="btn btn-primary header-cta" href={href(locale, "home") === "/" ? "/#download" : `${href(locale, "home")}#download`}>
            {t.download.short}
            <span className="dot" aria-hidden="true" />
          </Link>
          <MobileMenu
            items={items.map((i) => ({ ...i, current: current === i.key }))}
            labels={{ menu: t.nav.menu, close: t.nav.close, language: t.nav.language, home: t.nav.home }}
            homeHref={href(locale, "home")}
            locale={locale}
            alternates={alternates}
            repo={SITE.repo}
          />
        </div>
      </div>
    </header>
  );
}
