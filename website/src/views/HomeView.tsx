import { Check, Clock3, Globe, Image as ImageIcon, RefreshCw, ShieldCheck } from "lucide-react";
import Link from "next/link";
import type { Locale } from "@/content/types";
import { WALKTHROUGH } from "@/content/walkthrough";
import { release } from "@/config/release";
import { SITE } from "@/config/site";
import { getDict } from "@/i18n";
import { href } from "@/i18n/routes";
import { resolveRoute } from "@/lib/content";
import { Compat } from "@/components/Compat";
import { Download } from "@/components/Download";
import { nb } from "@/components/Inline";
import { AppCrop, shotPublished, shotSources, windowSources, type ShotSources } from "@/components/Media";
import { Walkthrough, type WalkChapterView, type WalkStepView } from "@/components/Walkthrough";

const LEDGER_ICONS = [Clock3, ShieldCheck, Globe, RefreshCw, ImageIcon];

/** The walkthrough for one language: only steps whose capture is published, each chapter with its guide link. */
function walkthrough(locale: Locale): WalkChapterView[] {
  const t = getDict(locale);
  const guides = href(locale, "guides");
  const out: WalkChapterView[] = [];
  for (const c of WALKTHROUGH) {
    const shots: Record<string, ShotSources> = {};
    const steps: WalkStepView[] = [];
    for (const s of c.steps) {
      const [title, text] = s.t[locale];
      if (s.term) {
        steps.push({ title, text, term: s.term });
        continue;
      }
      const real = s.state && shotPublished(s.state, locale);
      const state = real ? s.state : s.fallback && shotPublished(s.fallback, locale) ? s.fallback : undefined;
      if (!state) continue;
      const sheet = s.sheet ? windowSources(s.sheet, locale) : undefined;
      if (s.sheet && !sheet) continue;
      const box = real ? s.box : s.fallbackBox ?? s.box;
      const pre = s.pre && shotPublished(s.pre, locale) ? s.pre : undefined;
      for (const k of [state, pre]) if (k && !shots[k]) shots[k] = shotSources(k, locale);
      steps.push({ title, text, state, pre, box, sheet: sheet ?? undefined, cursor: Boolean(s.cursor && (box || s.at)), at: real ? s.at : undefined, drop: pre ? s.drop : undefined });
    }
    if (!steps.length) continue;
    const r = c.guide.startsWith("@") ? resolveRoute(locale, c.guide) : null;
    const guide = c.guide.startsWith("#")
      ? { href: `${guides}${c.guide}`, label: t.nav.guides }
      : { href: r?.href ?? guides, label: r?.title ?? (c.guide === "@privacy" ? t.privacy.title : t.nav.guides) };
    out.push({ id: c.id, icon: c.icon, label: c.t[locale], guide, shots, steps });
  }
  return out;
}

export function HomeView({ locale }: { locale: Locale }) {
  const t = getDict(locale);
  const h = t.home;
  const to = (ref: string) => resolveRoute(locale, ref)?.href ?? href(locale, "guides");
  return (
    <>
      <section className="hero" aria-labelledby="hero-title">
        <div className="wrap hero-head" id="download">
          <h1 id="hero-title">{nb(h.hero.title)}</h1>
          <p className="hero-lede">{nb(h.hero.lede)}</p>
          <Download locale={locale} requirements={false} />
          <ul className="hero-facts">
            {h.hero.facts.map((f) => <li key={f}><Check size={16} strokeWidth={2.2} aria-hidden="true" />{f}</li>)}
          </ul>
        </div>
        <div className="hero-stage" aria-labelledby="walk-title">
          <div className="wrap">
            <h2 id="walk-title" className="visually-hidden">{h.walk.title}</h2>
            <Walkthrough
              chapters={walkthrough(locale)}
              labels={h.walk}
              sizes="(min-width: 1260px) 1180px, calc(100vw - 2 * var(--gutter))"
            />
            <p className="hero-note">{h.hero.shotNote}</p>
          </div>
        </div>
      </section>

      <section className="sec sec-canvas tokens-sec" aria-labelledby="tokens-title">
        <div className="wrap tokens-grid">
          <figure className="tokens-figure">
            <AppCrop name="token" alt={h.tokens.alt} locale={locale} sizes="(min-width: 1024px) 460px, calc(100vw - 2 * var(--gutter))" />
          </figure>
          <div className="tokens-body">
            <h2 id="tokens-title" className="sec-title">{nb(h.tokens.heading)}</h2>
            <p className="sec-lede">{nb(h.tokens.lede)}</p>
            <Compat locale={locale} />
            <p className="tokens-note">{nb(h.tokens.eid)}</p>
            <p className="sec-cta">
              <Link className="text-link" href={href(locale, "devices")}>{h.tokens.cta}</Link>
              <Link className="text-link" href={href(locale, "drivers")}>{h.tokens.ctaDrivers}</Link>
            </p>
          </div>
        </div>
      </section>

      <section className="sec sec-paper compare-sec" aria-labelledby="switch-title">
        <div className="wrap">
          <div className="compare-head">
            <h2 id="switch-title" className="sec-title">{nb(h.switch.title)}</h2>
            <p className="sec-lede">{nb(h.switch.lede)}</p>
          </div>
          <table className="vs">
            <thead>
              <tr>
                <td />
                <th scope="col" className="vs-old">{h.switch.cols[1]}</th>
                <th scope="col" className="vs-new">
                  {/* eslint-disable-next-line @next/next/no-img-element */}
                  <img src="/brand/app-icon-256.webp" alt="" width={40} height={40} loading="lazy" />
                  {h.switch.cols[2]}
                </th>
              </tr>
            </thead>
            <tbody>
              {h.switch.rows.map((r) => (
                <tr key={r[0]}>
                  <th scope="row">{r[0]}</th>
                  <td className="vs-old">{r[1]}</td>
                  <td className="vs-new"><Check size={16} strokeWidth={2.4} aria-hidden="true" />{r[2]}</td>
                </tr>
              ))}
            </tbody>
          </table>
          <p className="compare-note">{nb(h.switch.note)} {nb(t.independence)}</p>
          <p className="sec-cta">
            <Link className="btn btn-primary" href={href(locale, "moldsign")}>{h.switch.cta}</Link>
          </p>
        </div>
      </section>

      <section className="sec sec-ink privacy-sec" aria-labelledby="privacy-title">
        <div className="wrap">
          <div className="privacy-head">
            <h2 id="privacy-title" className="sec-title">{nb(h.privacy.title)}</h2>
            <p className="sec-lede">{nb(h.privacy.text)}</p>
          </div>
          <ul className="ledger">
            {h.privacy.rows.map((r, i) => {
              const Icon = LEDGER_ICONS[i] ?? Globe;
              return (
                <li key={r.what}>
                  <Icon size={20} strokeWidth={1.6} aria-hidden="true" />
                  <h3>{r.what}</h3>
                  <p className="ledger-where">{nb(r.where)}</p>
                  <p className="ledger-why">{nb(r.why)}</p>
                </li>
              );
            })}
          </ul>
          <div className="privacy-sites">
            <h3>{h.privacy.sitesTitle}</h3>
            <p>{nb(h.privacy.sitesText)}</p>
            <p className="privacy-links">
              <span>{h.privacy.sitesLabel}</span>
              {h.privacy.sitesLinks.map((l) => <Link key={l.ref} href={to(l.ref)}>{l.label}</Link>)}
            </p>
          </div>
          <p className="sec-cta">
            <Link className="btn btn-light" href={href(locale, "privacy")}>{h.privacy.cta}</Link>
            <Link className="text-link on-ink" href={href(locale, "security")}>{h.privacy.ctaSecurity}</Link>
          </p>
        </div>
      </section>

      <section className="sec sec-paper trust-sec" aria-label={`${h.open.title}. ${h.legal.title}`}>
        <div className="wrap trust">
          <div>
            <h2 className="trust-title">{nb(h.open.title)}</h2>
            <p>{nb(h.open.text)}</p>
            <pre className="cmd"><code><span aria-hidden="true">% </span>shasum -a 256 Semna.dmg</code></pre>
            <p className="sec-cta">
              <Link className="text-link" href={href(locale, "opensource")}>{h.open.cta}</Link>
              <a className="text-link" href={SITE.repo} rel="noopener">{h.open.ctaRepo}</a>
            </p>
          </div>
          <div>
            <h2 className="trust-title">{nb(h.legal.title)}</h2>
            <p>{nb(h.legal.text)}</p>
            <p className="sec-cta"><Link className="text-link" href={href(locale, "signature")}>{h.legal.cta}</Link></p>
          </div>
        </div>
      </section>

      <section className="sec sec-canvas closing" aria-labelledby="closing-title">
        <div className="wrap closing-inner">
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img className="closing-icon" src="/brand/app-icon-256.webp" alt="" width={256} height={256} loading="lazy" />
          <div className="closing-body">
            <h2 id="closing-title" className="sec-title">{release ? h.closing.titleReady : h.closing.title}</h2>
            <p>{release ? h.closing.textReady : h.closing.text}</p>
            <Download locale={locale} />
            <p className="closing-links">
              <Link className="text-link" href={href(locale, "windows")}>Windows</Link>
              <Link className="text-link" href={href(locale, "linux")}>Linux</Link>
              <a className="text-link" href={SITE.releases} rel="noopener">{t.download.releases}</a>
            </p>
          </div>
        </div>
      </section>
    </>
  );
}
