import Link from "next/link";
import type { Locale } from "@/content/types";
import { getDict } from "@/i18n";
import { href } from "@/i18n/routes";

export function PageHead({ locale, title, lede, children }: { locale: Locale; title: string; lede?: string; children?: React.ReactNode }) {
  const t = getDict(locale);
  return (
    <header className="wrap page-head">
      <nav className="crumbs" aria-label="Breadcrumb">
        <ol><li><Link href={href(locale, "home")}>{t.nav.breadcrumbHome}</Link></li></ol>
      </nav>
      <h1>{title}</h1>
      {lede && <p className="lede">{lede}</p>}
      {children}
    </header>
  );
}
