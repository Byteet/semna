import type { Metadata } from "next";
import type { Locale } from "@/content/types";
import { SITE } from "@/config/site";
import { getDict } from "@/i18n";
import { DEFAULT_LOCALE, OG_LOCALE } from "@/i18n/routes";
import type { Alternates } from "@/components/LangSwitch";

export const abs = (path: string) => `${SITE.url}${path === "/" ? "" : path}` || SITE.url;

/** Title, description, canonical, hreflang (ro, ru, en, x-default to Romanian), Open Graph and Twitter. */
export function buildMetadata({
  locale, title, description, alternates, home = false, type = "website",
}: {
  locale: Locale;
  title: string;
  description: string;
  alternates: Alternates;
  home?: boolean;
  type?: "website" | "article";
}): Metadata {
  const t = getDict(locale);
  const full = `${title} | Semna`;
  const og = `${SITE.url}/og/og-${locale}.png`;
  return {
    metadataBase: new URL(SITE.url),
    title: { absolute: full },
    description,
    applicationName: "Semna",
    alternates: {
      canonical: abs(alternates[locale]),
      languages: {
        ro: abs(alternates.ro),
        ru: abs(alternates.ru),
        en: abs(alternates.en),
        "x-default": abs(alternates[DEFAULT_LOCALE]),
      },
    },
    openGraph: {
      type,
      siteName: "Semna",
      title: home ? full : title,
      description,
      url: abs(alternates[locale]),
      locale: OG_LOCALE[locale],
      alternateLocale: (Object.keys(OG_LOCALE) as Locale[]).filter((l) => l !== locale).map((l) => OG_LOCALE[l]),
      images: [{ url: og, width: 1200, height: 630, alt: t.meta.ogAlt }],
    },
    twitter: { card: "summary_large_image", title: full, description, images: [og] },
    robots: { index: true, follow: true },
  };
}
