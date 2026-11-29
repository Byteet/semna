import type { Collection, Locale } from "@/content/types";

export const LOCALES: Locale[] = ["ro", "ru", "en"];
export const DEFAULT_LOCALE: Locale = "ro";

export type PageKey =
  | "home"
  | "guides"
  | "troubleshooting"
  | "devices"
  | "drivers"
  | "faq"
  | "security"
  | "privacy"
  | "terms"
  | "windows"
  | "linux"
  | "moldsign"
  | "signature"
  | "opensource";

/** Localized, monolingual URL segments. Romanian lives at the root. */
const SEGMENTS: Record<Locale, Record<PageKey, string>> = {
  ro: {
    home: "",
    guides: "ghiduri",
    troubleshooting: "probleme",
    devices: "dispozitive",
    drivers: "drivere",
    faq: "intrebari",
    security: "securitate",
    privacy: "confidentialitate",
    terms: "termeni",
    windows: "windows",
    linux: "linux",
    moldsign: "trecere-de-la-moldsign",
    signature: "semnatura-electronica-calificata",
    opensource: "cod-deschis",
  },
  ru: {
    home: "",
    guides: "instrukcii",
    troubleshooting: "problemy",
    devices: "ustrojstva",
    drivers: "drajvery",
    faq: "voprosy",
    security: "bezopasnost",
    privacy: "konfidencialnost",
    terms: "usloviya",
    windows: "windows",
    linux: "linux",
    moldsign: "perehod-s-moldsign",
    signature: "kvalificirovannaya-podpis",
    opensource: "otkrytyj-kod",
  },
  en: {
    home: "",
    guides: "guides",
    troubleshooting: "troubleshooting",
    devices: "devices",
    drivers: "drivers",
    faq: "faq",
    security: "security",
    privacy: "privacy",
    terms: "terms",
    windows: "windows",
    linux: "linux",
    moldsign: "switch-from-moldsign",
    signature: "qualified-electronic-signature",
    opensource: "open-source",
  },
};

export const segment = (locale: Locale, key: PageKey) => SEGMENTS[locale][key];

const prefix = (locale: Locale) => (locale === DEFAULT_LOCALE ? "" : `/${locale}`);

export function href(locale: Locale, key: PageKey): string {
  const seg = SEGMENTS[locale][key];
  if (!seg) return prefix(locale) || "/";
  return `${prefix(locale)}/${seg}`;
}

export function articleHref(locale: Locale, collection: Collection, slug: string): string {
  return `${href(locale, collection)}/${slug}`;
}

export const HTML_LANG: Record<Locale, string> = { ro: "ro", ru: "ru", en: "en" };
export const OG_LOCALE: Record<Locale, string> = { ro: "ro_MD", ru: "ru_MD", en: "en_US" };
export const LOCALE_LABEL: Record<Locale, { short: string; name: string }> = {
  ro: { short: "RO", name: "Română" },
  ru: { short: "RU", name: "Русский" },
  en: { short: "EN", name: "English" },
};
