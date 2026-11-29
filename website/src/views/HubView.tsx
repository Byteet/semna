import Link from "next/link";
import type { Collection, Locale } from "@/content/types";
import { getDict } from "@/i18n";
import { articleHref, href } from "@/i18n/routes";
import { articles } from "@/lib/content";
import { abs } from "@/lib/seo";
import { JsonLd } from "@/components/JsonLd";
import { PageHead } from "@/components/PageHead";
import { Compat } from "@/components/Compat";

/** Troubleshooting and devices hubs: every page as a title and the one line answer under it. */
export function HubView({ collection, locale }: { collection: Exclude<Collection, "guides">; locale: Locale }) {
  const t = getDict(locale);
  const hub = t.hubs[collection];
  const list = articles(collection);
  return (
    <>
      <JsonLd
        data={{
          "@context": "https://schema.org",
          "@type": "CollectionPage",
          name: hub.title,
          description: hub.description,
          inLanguage: locale,
          url: abs(href(locale, collection)),
          hasPart: list.map((a) => ({ "@type": "TechArticle", headline: a[locale].title, url: abs(articleHref(locale, collection, a[locale].slug)) })),
        }}
      />
      <PageHead locale={locale} title={hub.title} lede={hub.lede} />
      <div className="wrap hub">
        {collection === "devices" && (
          <section aria-label={t.home.tokens.title}>
            <Compat locale={locale} />
            <p className="tokens-note">{t.home.tokens.eid}</p>
          </section>
        )}
        <ul className="hub-list">
          {list.map((a) => (
            <li key={a.id}>
              <Link href={articleHref(locale, collection, a[locale].slug)}>
                <strong>{a[locale].title}</strong>
                <span>{a[locale].description}</span>
              </Link>
            </li>
          ))}
        </ul>
        {collection === "devices" && (
          <p>
            <Link className="text-link" href={href(locale, "drivers")}>{t.drivers.title}</Link>
          </p>
        )}
      </div>
    </>
  );
}
