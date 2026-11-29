import type { Metadata } from "next";
import { notFound } from "next/navigation";
import type { Collection, Locale } from "@/content/types";
import { faq } from "@/content/faq";
import security from "@/content/pages/security";
import moldsign from "@/content/pages/moldsign";
import signature from "@/content/pages/signature";
import opensource from "@/content/pages/opensource";

const PAGE_SETS = { security, moldsign, signature, opensource } as const;
import { release } from "@/config/release";
import { SITE } from "@/config/site";
import { getDict } from "@/i18n";
import { LOCALES, articleHref, href, type PageKey } from "@/i18n/routes";
import { articles, findBySlug } from "@/lib/content";
import { abs, buildMetadata } from "@/lib/seo";
import { JsonLd } from "@/components/JsonLd";
import type { Alternates } from "@/components/LangSwitch";
import { Shell } from "@/components/Shell";
import { ArticleView } from "@/views/ArticleView";
import { DriversView } from "@/views/DriversView";
import { FaqView } from "@/views/FaqView";
import { GuidesHubView } from "@/views/GuidesHubView";
import { HomeView } from "@/views/HomeView";
import { HubView } from "@/views/HubView";
import { LegalView } from "@/views/LegalView";
import { SoonView } from "@/views/SoonView";

type StaticKey = Exclude<PageKey, never>;

const altFor = (key: PageKey): Alternates => ({ ro: href("ro", key), ru: href("ru", key), en: href("en", key) });

function titleFor(locale: Locale, key: StaticKey): { title: string; description: string } {
  const t = getDict(locale);
  switch (key) {
    case "home": return { title: t.meta.homeTitle, description: t.meta.homeDescription };
    case "guides": case "troubleshooting": case "devices": return { title: t.hubs[key].metaTitle, description: t.hubs[key].description };
    case "drivers": return { title: t.drivers.metaTitle, description: t.drivers.description };
    case "faq": return { title: faq[locale].metaTitle, description: faq[locale].description };
    case "security": case "moldsign": case "signature": case "opensource": return { title: PAGE_SETS[key][locale].metaTitle, description: PAGE_SETS[key][locale].description };
    case "privacy": case "terms": return { title: t[key].metaTitle, description: t[key].description };
    case "windows": case "linux": return { title: t[key].metaTitle, description: t[key].description };
  }
}

function homeJsonLd(locale: Locale) {
  const t = getDict(locale);
  return [
    {
      "@context": "https://schema.org",
      "@type": "SoftwareApplication",
      name: "Semna",
      url: abs(href(locale, "home")),
      description: t.meta.homeDescription,
      applicationCategory: "UtilitiesApplication",
      applicationSubCategory: t.meta.appCategory,
      operatingSystem: "macOS 15 or later",
      processorRequirements: "Apple Silicon (arm64) or Intel (x86_64)",
      inLanguage: ["ro", "ru", "en"],
      isAccessibleForFree: true,
      license: "https://opensource.org/license/mit",
      codeRepository: SITE.repo,
      image: `${SITE.url}/brand/app-icon-512.png`,
      offers: { "@type": "Offer", price: "0", priceCurrency: "MDL" },
      ...(release ? { softwareVersion: release.version, downloadUrl: release.dmgUrl } : {}),
      author: { "@type": "Organization", name: SITE.org.name, url: SITE.org.url },
      publisher: { "@type": "Organization", name: SITE.org.name, url: SITE.org.url },
    },
    {
      "@context": "https://schema.org",
      "@type": "Organization",
      name: SITE.org.name,
      legalName: SITE.org.legalName.replace(/[„”]/g, ""),
      url: SITE.org.url,
      email: SITE.org.email,
      logo: `${SITE.url}/brand/byteet-dark.svg`,
      address: { "@type": "PostalAddress", addressLocality: SITE.org.locality, addressCountry: SITE.org.country },
    },
    {
      "@context": "https://schema.org",
      "@type": "WebSite",
      name: "Semna",
      url: SITE.url,
      inLanguage: locale,
      publisher: { "@type": "Organization", name: SITE.org.name, url: SITE.org.url },
    },
  ];
}

/** A page with a fixed address in every language. */
export function staticPage(locale: Locale, key: StaticKey) {
  const alternates = altFor(key);
  return {
    metadata: (): Metadata => buildMetadata({ locale, ...titleFor(locale, key), alternates, home: key === "home" }),
    Page: function StaticPage() {
      let body: React.ReactNode;
      switch (key) {
        case "home": body = <><JsonLd data={homeJsonLd(locale)} /><HomeView locale={locale} /></>; break;
        case "guides": body = <GuidesHubView locale={locale} />; break;
        case "troubleshooting": case "devices": body = <HubView collection={key} locale={locale} />; break;
        case "drivers": body = <DriversView locale={locale} />; break;
        case "faq": body = <FaqView locale={locale} />; break;
        case "security": case "moldsign": case "signature": case "opensource": body = <ArticleView set={PAGE_SETS[key]} locale={locale} path={href(locale, key)} page={key} />; break;
        case "privacy": case "terms": body = <LegalView locale={locale} doc={key} />; break;
        case "windows": case "linux": body = <SoonView locale={locale} os={key} />; break;
      }
      return <Shell locale={locale} alternates={alternates} current={key}>{body}</Shell>;
    },
  };
}

/** A page inside a collection, at /<collection>/<localized slug>. */
export function articlePage(locale: Locale, collection: Collection) {
  type Props = { params: Promise<{ slug: string }> };
  const find = (slug: string) => findBySlug(collection, locale, slug);
  const altOf = (slug: string): Alternates | null => {
    const set = find(slug);
    if (!set) return null;
    return Object.fromEntries(LOCALES.map((l) => [l, articleHref(l, collection, set[l].slug)])) as Alternates;
  };
  return {
    params: () => articles(collection).map((a) => ({ slug: a[locale].slug })),
    metadata: async ({ params }: Props): Promise<Metadata> => {
      const { slug } = await params;
      const set = find(slug);
      if (!set) return {};
      return buildMetadata({ locale, title: set[locale].metaTitle, description: set[locale].description, alternates: altOf(slug)!, type: "article" });
    },
    Page: async function ArticlePage({ params }: Props) {
      const { slug } = await params;
      const set = find(slug);
      if (!set) notFound();
      const alternates = altOf(slug)!;
      return (
        <Shell locale={locale} alternates={alternates} current={collection}>
          <ArticleView set={set} locale={locale} collection={collection} path={alternates[locale]} />
        </Shell>
      );
    },
  };
}
