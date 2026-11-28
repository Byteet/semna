import type { Locale } from "@/content/types";
import { faq } from "@/content/faq";
import { abs } from "@/lib/seo";
import { href } from "@/i18n/routes";
import { Inline, plain } from "@/components/Inline";
import { JsonLd } from "@/components/JsonLd";
import { PageHead } from "@/components/PageHead";

export function FaqView({ locale }: { locale: Locale }) {
  const f = faq[locale];
  return (
    <>
      <JsonLd
        data={{
          "@context": "https://schema.org",
          "@type": "FAQPage",
          inLanguage: locale,
          url: abs(href(locale, "faq")),
          mainEntity: f.groups.flatMap((g) => g.items).map((i) => ({ "@type": "Question", name: i.q, acceptedAnswer: { "@type": "Answer", text: plain(i.a) } })),
        }}
      />
      <PageHead locale={locale} title={f.title} lede={f.lede} />
      <div className="wrap doc">
        <aside className="doc-aside">
          <nav className="toc" aria-label={f.title}>
            <ol>{f.groups.map((g) => <li key={g.id}><a href={`#${g.id}`}>{g.title}</a></li>)}</ol>
          </nav>
        </aside>
        <div className="prose faq-list">
          {f.groups.map((g) => (
            <section key={g.id} className="qa" style={{ marginTop: 0, marginBottom: 56 }} aria-labelledby={g.id}>
              <h2 id={g.id}>{g.title}</h2>
              {g.items.map((i) => (
                <details data-qa-allow="overlap" key={i.id} id={i.id}>
                  <summary>{i.q}</summary>
                  <div><p><Inline text={i.a} locale={locale} /></p></div>
                </details>
              ))}
            </section>
          ))}
        </div>
      </div>
    </>
  );
}
