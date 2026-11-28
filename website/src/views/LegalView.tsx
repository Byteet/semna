import type { Locale, Section } from "@/content/types";
import { getDict } from "@/i18n";
import { Blocks } from "@/components/Blocks";
import { PageHead } from "@/components/PageHead";

export function LegalView({ locale, doc }: { locale: Locale; doc: "privacy" | "terms" }) {
  const t = getDict(locale);
  const d = t[doc];
  return (
    <>
      <PageHead locale={locale} title={d.title} lede={d.lede}>
        <p className="meta-line">{t.legal.updated}</p>
      </PageHead>
      <div className="wrap doc">
        <aside className="doc-aside">
          <nav className="toc" aria-label={d.title}>
            <ol>{(d.sections as Section[]).map((s) => <li key={s.id}><a href={`#${s.id}`}>{s.h}</a></li>)}</ol>
          </nav>
        </aside>
        <article className="prose">
          {(d.sections as Section[]).map((s) => (
            <section key={s.id} aria-labelledby={s.id}>
              <h2 id={s.id}>{s.h}</h2>
              <Blocks blocks={s.blocks} locale={locale} />
            </section>
          ))}
        </article>
      </div>
    </>
  );
}
