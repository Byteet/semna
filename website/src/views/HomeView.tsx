import Link from "next/link";
import { Clock, HardDriveDownload, Laptop, Monitor, PenLine, ShieldCheck, Terminal, Usb } from "lucide-react";
import type { Locale } from "@/content/types";
import { faq } from "@/content/faq";
import { release } from "@/config/release";
import { SITE } from "@/config/site";
import { getDict } from "@/i18n";
import { href } from "@/i18n/routes";
import { resolveRoute } from "@/lib/content";
import { Download } from "@/components/Download";
import { FeatureShowcase } from "@/components/FeatureShowcase";
import { InView } from "@/components/InView";
import { Inline, nb } from "@/components/Inline";
import { Seal } from "@/components/Mark";
import { SCREENS, SignPdfScreen, type ScreenId } from "@/components/app/screens";

const TEASER = ["free", "which-tokens", "legal-validity", "data-storage"];

export function HomeView({ locale }: { locale: Locale }) {
  const t = getDict(locale);
  const h = t.home;
  const stepIcons = [HardDriveDownload, Usb, PenLine];
  const ledgerIcons = [Clock, ShieldCheck, Laptop];
  const allFaq = faq[locale].groups.flatMap((g) => g.items);
  const teaser = TEASER.map((id) => allFaq.find((f) => f.id === id)).filter(Boolean) as typeof allFaq;
  const install = resolveRoute(locale, "@guides/install-mac")?.href ?? href(locale, "guides");
  const msign = resolveRoute(locale, "@guides/msign-mac")?.href ?? href(locale, "guides");

  return (
    <>
      <section className="hero" aria-labelledby="hero-title">
        <div className="wrap hero-grid">
          <div className="hero-copy" id="download">
            <h1 id="hero-title">
              <span className="ink">{nb(h.hero.title)}</span>
              <span className="stop">.</span>
            </h1>
            <p className="lede">{nb(h.hero.lede)}</p>
            <div className="hero-actions">
              <Download locale={locale} />
            </div>
            <p className="hero-legal">{nb(t.independence)}</p>
          </div>
          <div className="hero-stage">
            <div className="hero-slab" aria-hidden="true">
              <Seal className="seal" />
            </div>
            <div className="hero-window">
              <SignPdfScreen ui={t.ui} id="hero" />
            </div>
          </div>
        </div>
      </section>

      <section className="band band-paper" aria-labelledby="steps-title">
        <div className="wrap">
          <div className="steps-head">
            <h2 id="steps-title">{nb(h.steps.title)}</h2>
          </div>
          <InView as="ol" className="steps">
            <svg className="steps-stroke" viewBox="0 0 800 80" preserveAspectRatio="none" aria-hidden="true">
              <path d="M0 40 C 90 4, 170 4, 230 34 S 330 76, 400 40 S 520 2, 600 30 S 730 70, 800 40" fill="none" stroke="currentColor" strokeWidth="2.5" strokeLinecap="round" pathLength={1} />
            </svg>
            {h.steps.items.map((s, i) => {
              const Icon = stepIcons[i];
              return (
                <li key={s.title}>
                  <span className="step-icon"><Icon size={26} strokeWidth={1.7} aria-hidden="true" /></span>
                  <h3>{s.title}<span className="stop">.</span></h3>
                  <p>{nb(s.text)}</p>
                </li>
              );
            })}
          </InView>
          <div className="band-cta steps-cta">
            <Link className="btn btn-primary" href={install}>{h.steps.cta}<span className="dot" aria-hidden="true" /></Link>
            <Link className="text-link" href={href(locale, "drivers")}>{h.steps.ctaDrivers}</Link>
          </div>
        </div>
      </section>

      <section className="band band-canvas" aria-labelledby="features-title">
        <div className="wrap">
          <h2 id="features-title">{nb(h.features.title)}</h2>
          <FeatureShowcase
            label={h.features.indexLabel}
            items={h.features.items.map((f) => ({ id: f.id, name: f.name }))}
            panels={h.features.items.map((f) => {
              const Screen = SCREENS[f.id as ScreenId];
              return (
                <>
                  <Screen ui={t.ui} id={f.id} />
                  <div className="feature-copy">
                    <h3>{nb(f.title)}</h3>
                    <p>{nb(f.text)}</p>
                  </div>
                </>
              );
            })}
          />
          <div className="band-cta">
            {release ? (
              <Download locale={locale} compact />
            ) : (
              <Link className="btn btn-quiet" href={install}>{h.features.ctaSoon}<span className="dot" aria-hidden="true" /></Link>
            )}
            <Link className="text-link" href={`${href(locale, "guides")}`}>{t.hubs.guides.title}</Link>
          </div>
        </div>
      </section>

      <section className="band band-ink" aria-labelledby="privacy-title">
        <div className="bg" aria-hidden="true">
          <picture>
            <source type="image/avif" srcSet="/img/indigo-800.avif 800w, /img/indigo-1200.avif 1200w, /img/indigo-2000.avif 2000w" sizes="100vw" />
            <img src="/img/indigo-1200.webp" srcSet="/img/indigo-800.webp 800w, /img/indigo-1200.webp 1200w, /img/indigo-2000.webp 2000w" sizes="100vw" alt="" loading="lazy" decoding="async" width={2000} height={1131} />
          </picture>
        </div>
        <div className="wrap">
          <h2 id="privacy-title">{nb(h.privacy.title)}</h2>
          <p className="lede">{nb(h.privacy.text)}</p>
          <ul className="ledger">
            {h.privacy.rows.map((r, i) => {
              const Icon = ledgerIcons[i];
              return (
                <li key={r.what}>
                  <span className="ico"><Icon size={20} strokeWidth={1.8} aria-hidden="true" /></span>
                  <span className="what">{r.what}</span>
                  <span className="where">{nb(r.where)}</span>
                  <span className="why">{nb(r.why)}</span>
                </li>
              );
            })}
          </ul>
          <div className="band-cta">
            <Link className="text-link" href={href(locale, "privacy")}>{h.privacy.cta}</Link>
            <Link className="text-link" href={href(locale, "security")}>{h.privacy.ctaSecurity}</Link>
          </div>
        </div>
      </section>

      <section className="band band-canvas" aria-labelledby="compare-title">
        <div className="wrap">
          <h2 id="compare-title">{nb(h.compare.title)}</h2>
          <p className="lede">{nb(h.compare.lede)}</p>
          <table className="compare">
            <thead>
              <tr>
                <td />
                <th scope="col">{h.compare.cols[1]}</th>
                <th scope="col" className="semna">{h.compare.cols[2]}</th>
              </tr>
            </thead>
            <tbody>
              {h.compare.rows.map((r) => (
                <tr key={r[0]}>
                  <th scope="row">{r[0]}</th>
                  <td>{r[1]}</td>
                  <td className="semna">{r[2]}</td>
                </tr>
              ))}
            </tbody>
          </table>
          <p className="compare-note">{nb(h.compare.note)} {nb(t.independence)}</p>
          <div className="band-cta">
            <Link className="text-link" href={msign}>{h.compare.cta}</Link>
          </div>
        </div>
      </section>

      <section className="band band-photo" aria-labelledby="platforms-title">
        <div className="bg" aria-hidden="true">
          <picture>
            <source type="image/avif" srcSet="/img/paper-800.avif 800w, /img/paper-1200.avif 1200w, /img/paper-2000.avif 2000w" sizes="100vw" />
            <img src="/img/paper-1200.webp" srcSet="/img/paper-800.webp 800w, /img/paper-1200.webp 1200w, /img/paper-2000.webp 2000w" sizes="100vw" alt="" loading="lazy" decoding="async" width={2000} height={1131} />
          </picture>
        </div>
        <div className="wrap">
          <h2 id="platforms-title">{nb(h.platforms.title)}</h2>
          <ul className="platforms">
            <li>
              <a className="platform" href={release ? release.dmgUrl : SITE.releases} rel="noopener">
                <span className="ico"><Laptop size={22} strokeWidth={1.7} aria-hidden="true" /></span>
                <span className="name">{h.platforms.mac.name}</span>
                <span className="desc">{nb(h.platforms.mac.text)}</span>
                <span className="state">{release ? h.platforms.available : h.platforms.inPrep}</span>
              </a>
            </li>
            <li>
              <Link className="platform later" href={href(locale, "windows")}>
                <span className="ico"><Monitor size={22} strokeWidth={1.7} aria-hidden="true" /></span>
                <span className="name">{h.platforms.windows.name}</span>
                <span className="desc">{h.platforms.windows.text}</span>
                <span className="state">{h.platforms.soon}</span>
              </Link>
            </li>
            <li>
              <Link className="platform later" href={href(locale, "linux")}>
                <span className="ico"><Terminal size={22} strokeWidth={1.7} aria-hidden="true" /></span>
                <span className="name">{h.platforms.linux.name}</span>
                <span className="desc">{h.platforms.linux.text}</span>
                <span className="state">{h.platforms.soon}</span>
              </Link>
            </li>
          </ul>
          <div className="band-cta">
            <a className="text-link" href={SITE.repo} rel="noopener">{h.platforms.cta}</a>
          </div>
        </div>
      </section>

      <section className="band band-paper" aria-labelledby="faq-title">
        <div className="wrap">
          <h2 id="faq-title">{h.faq.title}</h2>
          <div className="faq-teaser">
            {teaser.map((f) => (
              <div key={f.id}>
                <h3>{f.q}</h3>
                <p><Inline text={f.a} locale={locale} /></p>
              </div>
            ))}
          </div>
          <div className="band-cta">
            <Link className="btn btn-quiet" href={href(locale, "faq")}>{h.faq.cta}<span className="dot" aria-hidden="true" /></Link>
          </div>
        </div>
      </section>
    </>
  );
}

