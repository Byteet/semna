import type { Collection, Locale } from "@/content/types";
import { getDict } from "@/i18n";
import { LOCALES, LOCALE_LABEL, articleHref, href, type PageKey } from "@/i18n/routes";
import { articles } from "@/lib/content";
import { abs } from "@/lib/seo";

/**
 * https://semna.md/llms.txt: a plain index of the site for language models and other readers (llmstxt.org
 * format). Built once at export time from the same content as the pages, so it never drifts. No tracking.
 */
export const dynamic = "force-static";

const COLLECTIONS: Collection[] = ["guides", "troubleshooting", "devices"];
const PAGES: PageKey[] = ["moldsign", "signature", "opensource", "drivers", "faq", "security", "privacy", "terms"];

function section(locale: Locale): string {
  const t = getDict(locale);
  const lines: string[] = [`## ${LOCALE_LABEL[locale].name}`, "", `- [Semna](${abs(href(locale, "home"))}): ${t.meta.homeDescription}`];
  for (const c of COLLECTIONS) {
    lines.push("", `### ${t.hubs[c].title}`, "");
    for (const a of articles(c)) {
      const page = a[locale];
      lines.push(`- [${page.title}](${abs(articleHref(locale, c, page.slug))}): ${page.description}`);
    }
  }
  lines.push("", "### Semna", "");
  for (const p of PAGES) {
    const label =
      p === "moldsign" || p === "signature" || p === "opensource" ? t.nav[p] : p === "drivers" ? t.drivers.title : p === "faq" ? t.nav.faq : p === "security" ? t.nav.security : p === "privacy" ? t.privacy.title : t.terms.title;
    lines.push(`- [${label}](${abs(href(locale, p))})`);
  }
  return lines.join("\n");
}

export function GET() {
  const body = [
    "# Semna",
    "",
    "> Semna is a free, open source macOS app for signing documents with Moldovan STISC USB signature tokens (PKCS#11). It runs locally, stores nothing on any server, and is independent, not affiliated with STISC. The site is in Romanian, Russian and English.",
    "",
    ...LOCALES.map(section).flatMap((s) => [s, ""]),
  ].join("\n");
  return new Response(body, { headers: { "Content-Type": "text/plain; charset=utf-8" } });
}
