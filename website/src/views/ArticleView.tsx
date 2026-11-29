import Link from "next/link";
import type { ArticleSet, Collection, Locale } from "@/content/types";
import { SITE } from "@/config/site";
import { getDict } from "@/i18n";
import { href, type PageKey } from "@/i18n/routes";
import { release } from "@/config/release";
import { resolveRoute } from "@/lib/content";
import { abs } from "@/lib/seo";
import { Blocks } from "@/components/Blocks";
import { Inline, plain } from "@/components/Inline";
import { JsonLd } from "@/components/JsonLd";

const DATE: Record<Locale, string> = { ro: "ro-MD", ru: "ru-RU", en: "en-GB" };

export function ArticleView({ set, locale, collection, path, page }: { set: ArticleSet; locale: Locale; collection?: Collection; path: string; page?: PageKey }) {
  const t = getDict(locale);
  const a = set[locale];
  const crumbs = [{ name: t.nav.breadcrumbHome, href: href(locale, "home") }];
  if (collection) crumbs.push({ name: t.hubs[collection].title, href: href(locale, collection) });
  const related = set.related.map((r) => resolveRoute(locale, r)).filter((r): r is { href: string; title: string } => !!r && !!r.title);
  const updated = new Date(set.updated).toLocaleDateString(DATE[locale], { day: "numeric", month: "long", year: "numeric" });

  const ld: unknown[] = [
    {
      "@context": "https://schema.org",
      "@type": "BreadcrumbList",
      itemListElement: [...crumbs, { name: a.title, href: path }].map((c, i) => ({ "@type": "ListItem", position: i + 1, name: c.name, item: abs(c.href) })),
    },
    {
      "@context": "https://schema.org",
      "@type": "TechArticle",
      headline: a.title,
      description: a.description,
      inLanguage: locale,
      dateModified: set.updated,
      mainEntityOfPage: abs(path),
      author: { "@type": "Organization", name: SITE.org.name, url: SITE.org.url },
      publisher: { "@type": "Organization", name: SITE.org.name, url: SITE.org.url },
      about: { "@type": "SoftwareApplication", name: "Semna", operatingSystem: "macOS 15 or later", applicationCategory: "UtilitiesApplication" },
    },
  ];
  if (a.howTo) {
    const steps = a.sections.flatMap((s) => s.blocks.flatMap((b) => (b.t === "steps" ? b.items : [])));
    if (steps.length)
      ld.push({
        "@context": "https://schema.org",
        "@type": "HowTo",
        name: a.title,
        description: a.description,
        inLanguage: locale,
        step: steps.map((s, i) => ({ "@type": "HowToStep", position: i + 1, text: plain(s) })),
      });
  }
  if (a.faq?.length)
    ld.push({
      "@context": "https://schema.org",
      "@type": "FAQPage",
      inLanguage: locale,
      mainEntity: a.faq.map((f) => ({ "@type": "Question", name: f.q, acceptedAnswer: { "@type": "Answer", text: plain(f.a) } })),
    });

  return (
    <>
      <JsonLd data={ld} />
      <header className="wrap page-head">
        <nav className="crumbs" aria-label="Breadcrumb">
          <ol>
            {crumbs.map((c) => <li key={c.href}><Link href={c.href}>{c.name}</Link></li>)}
          </ol>
        </nav>
        <h1>{a.title}</h1>
        <p className="lede"><Inline text={a.lede} locale={locale} /></p>
        <p className="meta-line">{t.article.updated} <time dateTime={set.updated}>{updated}</time></p>
      </header>
      <div className="wrap doc">
        <aside className="doc-aside">
          <nav className="toc" aria-label={t.article.onThisPage}>
            <p>{t.article.onThisPage}</p>
            <ol>
              {a.sections.map((s) => <li key={s.id}><a href={`#${s.id}`}>{s.h}</a></li>)}
              {a.faq?.length ? <li><a href="#faq">{t.article.faq}</a></li> : null}
            </ol>
          </nav>
        </aside>
        <article className="prose">
          {page === "opensource" && release ? (
            <div className="release-sum">
              <p>{t.download.available} {release.version}</p>
              <code>{release.sha256}</code>
            </div>
          ) : null}
          {a.sections.map((s) => (
            <section key={s.id} aria-labelledby={s.id}>
              <h2 id={s.id}>{s.h}</h2>
              <Blocks blocks={s.blocks} locale={locale} />
            </section>
          ))}
          {a.faq?.length ? (
            <section className="qa" aria-labelledby="faq">
              <h2 id="faq">{t.article.faq}</h2>
              {a.faq.map((f) => (
                <details data-qa-allow="overlap" key={f.q}>
                  <summary>{f.q}</summary>
                  <div><p><Inline text={f.a} locale={locale} /></p></div>
                </details>
              ))}
            </section>
          ) : null}
          {related.length ? (
            <nav className="related" aria-labelledby="related">
              <h2 id="related">{t.article.related}</h2>
              <ul>{related.map((r) => <li key={r.href}><Link href={r.href}>{r.title}</Link></li>)}</ul>
            </nav>
          ) : null}
          <p className="report">
            {t.article.report} <a className="text-link" href={SITE.issues} rel="noopener">{t.article.reportCta}</a>
          </p>
          <p className="report">{t.independence}</p>
        </article>
      </div>
    </>
  );
}
