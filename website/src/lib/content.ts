import { ARTICLES } from "@/content/articles";
import type { Article, ArticleSet, Collection, Locale } from "@/content/types";
import { articleHref, href, type PageKey } from "@/i18n/routes";

/** Display order inside each hub. Unknown ids go last, alphabetically. */
const ORDER: Record<Collection, string[]> = {
  guides: [
    "install-mac", "pin-puk", "sign-pdf-mac", "xades-file", "p7s-file", "verify-signature",
    "msign-mac", "maib-business-mac", "mpass-mac", "e-factura-mac",
  ],
  troubleshooting: [
    "moldsign-server-not-working", "no-certificate-found", "token-not-detected-mac", "msign-unknown-error", "moldsign-2-4-14",
  ],
  devices: ["epass2003", "safenet-etoken", "bit4id", "idprime", "cryptomate64"],
};

export const GUIDE_GROUPS: { key: "start" | "files" | "web"; ids: string[] }[] = [
  { key: "start", ids: ["install-mac", "pin-puk"] },
  { key: "files", ids: ["sign-pdf-mac", "xades-file", "p7s-file", "verify-signature"] },
  { key: "web", ids: ["msign-mac", "maib-business-mac", "mpass-mac", "e-factura-mac"] },
];

export function articles(collection: Collection): ArticleSet[] {
  const order = ORDER[collection];
  return [...ARTICLES[collection]].sort((a, b) => {
    const ia = order.indexOf(a.id), ib = order.indexOf(b.id);
    if (ia === -1 && ib === -1) return a.id.localeCompare(b.id);
    if (ia === -1) return 1;
    if (ib === -1) return -1;
    return ia - ib;
  });
}

export function findArticle(collection: Collection, id: string): ArticleSet | undefined {
  return ARTICLES[collection].find((a) => a.id === id);
}

export function findBySlug(collection: Collection, locale: Locale, slug: string): ArticleSet | undefined {
  return ARTICLES[collection].find((a) => a[locale].slug === slug);
}

const PAGE_KEYS: PageKey[] = [
  "home", "guides", "troubleshooting", "devices", "drivers", "faq", "security", "privacy", "terms", "windows", "linux", "moldsign", "signature", "opensource",
];
const COLLECTIONS: Collection[] = ["guides", "troubleshooting", "devices"];

/** Resolves "@guides/msign-mac", "@drivers" or a related id like "guides/msign-mac" / "security". */
export function resolveRoute(locale: Locale, ref: string): { href: string; title?: string } | null {
  const r = ref.replace(/^@/, "");
  const [head, id] = r.split("/");
  if (id && (COLLECTIONS as string[]).includes(head)) {
    const set = findArticle(head as Collection, id);
    if (!set) return null;
    return { href: articleHref(locale, head as Collection, set[locale].slug), title: set[locale].title };
  }
  if ((PAGE_KEYS as string[]).includes(head)) return { href: href(locale, head as PageKey) };
  return null;
}

export type { Article, ArticleSet };
