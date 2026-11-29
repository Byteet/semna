import Link from "next/link";
import type { Locale } from "@/content/types";
import { getDict } from "@/i18n";
import { articleHref, href } from "@/i18n/routes";
import { findArticle } from "@/lib/content";
import { abs } from "@/lib/seo";
import { JsonLd } from "@/components/JsonLd";
import { PageHead } from "@/components/PageHead";
import moldsign from "@/content/pages/moldsign";
import signature from "@/content/pages/signature";

/**
 * Guides hub. Sections carry the feature ids the README links to (#sign-pdf, #sign-files, #verify,
 * #websites, #token, #batch, #protect, #history), identical in all three languages.
 */
const SECTIONS: { id: string; guides: string[] }[] = [
  { id: "sign-pdf", guides: ["sign-pdf-mac"] },
  { id: "sign-files", guides: ["xades-file", "p7s-file"] },
  { id: "verify", guides: ["verify-signature"] },
  { id: "websites", guides: ["msign-mac", "maib-business-mac", "mpass-mac", "e-factura-mac"] },
  { id: "token", guides: ["pin-puk"] },
  { id: "batch", guides: ["sign-pdf-mac"] },
  { id: "protect", guides: [] },
  { id: "history", guides: [] },
];

/** The developers group: the command line tool and the MCP server for AI assistants. Anchor "#developers". */
const DEVELOPERS: Record<Locale, { title: string; text: string }> = {
  ro: {
    title: "Pentru dezvoltatori și agenți AI",
    text: "Semnezi și verifici din Terminal cu comanda semna, iar asistenții AI pot verifica documente și ți le pot pregăti pentru semnare, fără acces la PIN.",
  },
  ru: {
    title: "Для разработчиков и ИИ-агентов",
    text: "Подписывайте и проверяйте из Терминала командой semna, а ИИ-ассистенты могут проверять документы и готовить их к подписи без доступа к PIN.",
  },
  en: {
    title: "For developers and AI agents",
    text: "Sign and verify from Terminal with the semna command, and let AI assistants check documents and prepare them for you to sign, with no access to your PIN.",
  },
};
const DEVELOPER_GUIDES = ["cli", "mcp"];

export function GuidesHubView({ locale }: { locale: Locale }) {
  const t = getDict(locale);
  const hub = t.hubs.guides;
  const features = t.home.features.items;
  const install = findArticle("guides", "install-mac");
  const link = (id: string) => {
    const a = findArticle("guides", id);
    return a ? { href: articleHref(locale, "guides", a[locale].slug), title: a[locale].title, desc: a[locale].description, id } : null;
  };
  const allLinks = ["install-mac", ...SECTIONS.flatMap((s) => s.guides), ...DEVELOPER_GUIDES].filter((v, i, arr) => arr.indexOf(v) === i).map(link).filter(Boolean);
  return (
    <>
      <JsonLd
        data={{
          "@context": "https://schema.org",
          "@type": "CollectionPage",
          name: hub.title,
          description: hub.description,
          inLanguage: locale,
          url: abs(href(locale, "guides")),
          hasPart: allLinks.map((l) => ({ "@type": "TechArticle", headline: l!.title, url: abs(l!.href) })),
        }}
      />
      <PageHead locale={locale} title={hub.title} lede={hub.lede} />
      <div className="wrap hub">
        {install && (
          <section className="hub-group" id="start" aria-labelledby="start-h">
            <h2 id="start-h">{hub.groups.start}</h2>
            <ul className="hub-list">
              {[link("install-mac")].filter(Boolean).map((l) => (
                <li key={l!.id}><Link href={l!.href}><strong>{l!.title}</strong><span>{l!.desc}</span></Link></li>
              ))}
              <li>
                <Link href={href(locale, "drivers")}><strong>{t.drivers.title}</strong><span>{t.drivers.description}</span></Link>
              </li>
              <li>
                <Link href={href(locale, "moldsign")}><strong>{moldsign[locale].title}</strong><span>{moldsign[locale].description}</span></Link>
              </li>
              <li>
                <Link href={href(locale, "signature")}><strong>{signature[locale].title}</strong><span>{signature[locale].description}</span></Link>
              </li>
            </ul>
          </section>
        )}
        {SECTIONS.map((s) => {
          const f = features.find((x) => x.id === s.id)!;
          const links = s.guides.map(link).filter(Boolean);
          return (
            <section key={s.id} className="hub-group" id={s.id} aria-labelledby={`${s.id}-h`} style={{ scrollMarginTop: 96 }}>
              <h2 id={`${s.id}-h`}>{f.name}</h2>
              <p style={{ maxWidth: "46rem", marginBottom: 6 }}>{f.title}. {f.text}</p>
              {links.length > 0 && (
                <ul className="hub-list">
                  {links.map((l) => (
                    <li key={l!.id}><Link href={l!.href}><strong>{l!.title}</strong><span>{l!.desc}</span></Link></li>
                  ))}
                  {s.id === "websites" && (
                    <li><Link href={href(locale, "security")}><strong>{t.nav.security}</strong><span>{t.home.privacy.ctaSecurity}</span></Link></li>
                  )}
                </ul>
              )}
            </section>
          );
        })}
        <section className="hub-group" id="developers" aria-labelledby="developers-h" style={{ scrollMarginTop: 96 }}>
          <h2 id="developers-h">{DEVELOPERS[locale].title}</h2>
          <p style={{ maxWidth: "46rem", marginBottom: 6 }}>{DEVELOPERS[locale].text}</p>
          <ul className="hub-list">
            {DEVELOPER_GUIDES.map(link).filter(Boolean).map((l) => (
              <li key={l!.id}><Link href={l!.href}><strong>{l!.title}</strong><span>{l!.desc}</span></Link></li>
            ))}
          </ul>
        </section>
      </div>
    </>
  );
}
