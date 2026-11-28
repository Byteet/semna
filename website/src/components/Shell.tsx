import type { ReactNode } from "react";
import type { Locale } from "@/content/types";
import { getDict } from "@/i18n";
import type { PageKey } from "@/i18n/routes";
import { Footer } from "./Footer";
import { Header } from "./Header";
import { LangCurtain } from "./LangCurtain";
import { Mark } from "./Mark";
import type { Alternates } from "./LangSwitch";

/** Header, main and footer. Pages render it so the language switch knows each page's translations. */
export function Shell({ locale, alternates, current, children }: { locale: Locale; alternates: Alternates; current?: PageKey; children: ReactNode }) {
  const t = getDict(locale);
  return (
    <div className="site">
      <a className="skip" href="#main">{t.nav.skip}</a>
      <Header locale={locale} alternates={alternates} current={current} />
      <main id="main">{children}</main>
      <Footer locale={locale} alternates={alternates} />
      <div className="curtain" aria-hidden="true"><Mark tone="glyph" detail animated /></div>
      <LangCurtain />
    </div>
  );
}
