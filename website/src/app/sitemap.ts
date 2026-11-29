import type { MetadataRoute } from "next";
import type { Collection, Locale } from "@/content/types";
import { LOCALES, articleHref, href, type PageKey } from "@/i18n/routes";
import { articles } from "@/lib/content";
import { abs } from "@/lib/seo";

export const dynamic = "force-static";

const PAGES: PageKey[] = ["home", "guides", "troubleshooting", "devices", "drivers", "faq", "security", "privacy", "terms", "windows", "linux", "moldsign", "signature", "opensource"];
const COLLECTIONS: Collection[] = ["guides", "troubleshooting", "devices"];
const BUILD_DATE = "2026-11-28";

export default function sitemap(): MetadataRoute.Sitemap {
  const out: MetadataRoute.Sitemap = [];
  const push = (paths: Record<Locale, string>, lastModified: string, priority: number) => {
    const languages = { ...Object.fromEntries(LOCALES.map((l) => [l, abs(paths[l])])), "x-default": abs(paths.ro) };
    for (const l of LOCALES) out.push({ url: abs(paths[l]), lastModified, priority, alternates: { languages } });
  };
  for (const p of PAGES) {
    push(Object.fromEntries(LOCALES.map((l) => [l, href(l, p)])) as Record<Locale, string>, BUILD_DATE, p === "home" ? 1 : p === "privacy" || p === "terms" ? 0.3 : 0.7);
  }
  for (const c of COLLECTIONS) {
    for (const a of articles(c)) {
      push(Object.fromEntries(LOCALES.map((l) => [l, articleHref(l, c, a[l].slug)])) as Record<Locale, string>, a.updated, 0.6);
    }
  }
  return out;
}
