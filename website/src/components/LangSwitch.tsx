import type { Locale } from "@/content/types";
import { LOCALES, LOCALE_LABEL } from "@/i18n/routes";

export type Alternates = Record<Locale, string>;

/** Links to the same page in each language. Plain links: each language is its own document. */
export function LangSwitch({ locale, alternates, label }: { locale: Locale; alternates: Alternates; label: string }) {
  return (
    <nav className="lang" aria-label={label}>
      {LOCALES.map((l) => (
        <a
          key={l}
          href={alternates[l]}
          hrefLang={l}
          lang={l}
          aria-current={l === locale ? "true" : undefined}
          title={LOCALE_LABEL[l].name}
        >
          <span aria-hidden="true">{LOCALE_LABEL[l].short}</span>
          <span className="visually-hidden">{LOCALE_LABEL[l].name}</span>
        </a>
      ))}
    </nav>
  );
}
