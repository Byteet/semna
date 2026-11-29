import { existsSync } from "node:fs";
import path from "node:path";
import Link from "next/link";
import { AppClip } from "@/components/AppClip";
import type { Locale } from "@/content/types";
import { release } from "@/config/release";
import { SITE } from "@/config/site";
import { getDict } from "@/i18n";
import { href } from "@/i18n/routes";
import { resolveRoute } from "@/lib/content";
import { Compat } from "@/components/Compat";
import { Download } from "@/components/Download";
import { nb } from "@/components/Inline";
import { AppShot, Photo } from "@/components/Media";
import { SignFlow } from "@/components/SignFlow";

/**
 * When a real screen recording of the app is added as public/video/app-nav.webm, app-nav.mp4 and app-nav-poster.webp
 * (about 1600 x 1086, muted, a few seconds, looping), the hero shows it instead of the still screenshot.
 */
const CLIP = ["app-nav.webm", "app-nav.mp4", "app-nav-poster.webp"].every((f) => existsSync(path.join(process.cwd(), "public", "video", f)));

export function HomeView({ locale }: { locale: Locale }) {
  const t = getDict(locale);
  const h = t.home;
  const to = (ref: string) => resolveRoute(locale, ref)?.href ?? href(locale, "guides");
  const guides = href(locale, "guides");
  return (
    <>
      <section className="hero" aria-labelledby="hero-title">
        <div className="wrap hero-grid">
          <div className="hero-copy" id="download">
            <h1 id="hero-title">
              {nb(h.hero.title)}
              <span className="stop">.</span>
            </h1>
            <p className="hero-lede">{nb(h.hero.lede)}</p>
            <Download locale={locale} requirements={false} />
            <ul className="hero-facts">
              {h.hero.facts.map((f) => <li key={f}>{f}</li>)}
            </ul>
          </div>
          <figure className="hero-photo">
            <Photo id="desk" alt={h.hero.photoAlt} sizes="(min-width: 1024px) 42vw, 100vw" eager />
          </figure>
          <figure className="hero-shot">
            {CLIP ? (
              <picture><AppClip base="/video/app-nav" poster="/video/app-nav-poster.webp" label={h.hero.shotAlt} width={1600} height={1086} /></picture>
            ) : (
              <AppShot state="03-sign-pdf" alt={h.hero.shotAlt} locale={locale} sizes="(min-width: 1400px) 1080px, (min-width: 1024px) 78vw, 100vw" />
            )}
            <figcaption>{h.hero.shotCaption}</figcaption>
          </figure>
        </div>
      </section>

      <section className="sec sec-paper" aria-labelledby="audience-title">
        <div className="wrap">
          <h2 id="audience-title" className="sec-title">{nb(h.audience.title)}</h2>
          <div className="runin">
            {h.audience.items.map((a) => (
              <p key={a.who}>
                <strong>{a.who}.</strong> {nb(a.text)}{" "}
                <span className="runin-links">
                  {a.links.map((l) => <Link key={l.ref} className="text-link" href={to(l.ref)}>{l.label}</Link>)}
                </span>
              </p>
            ))}
          </div>
        </div>
      </section>

      <section className="sec sec-canvas" aria-labelledby="flow-title">
        <div className="wrap">
          <h2 id="flow-title" className="sec-title">{h.flow.title}</h2>
          <SignFlow
            label={h.flow.title}
            steps={h.flow.steps.map((s) => ({ title: s.title, text: s.text }))}
            shots={h.flow.steps.map((s) => (
              <AppShot key={s.state} state={s.state} alt={s.alt} locale={locale} sizes="(min-width: 1024px) 56vw, 100vw" />
            ))}
          />
          <p className="sec-cta">
            <Link className="btn btn-quiet" href={to("@guides/sign-pdf-mac")}>{h.flow.cta}</Link>
            <Link className="text-link" href={to("@guides/install-mac")}>{t.hubs.guides.groups.start}</Link>
          </p>
        </div>
      </section>

      <section className="sec sec-paper" aria-labelledby="features-title">
        <div className="wrap">
          <h2 id="features-title" className="sec-title">{h.features.title}</h2>
          <ul className="index">
            {h.features.items.map((f) => (
              <li key={f.id}>
                <Link href={`${guides}#${f.id}`}>
                  <span className="index-name">{f.name}</span>
                  <span className="index-line">{f.title}</span>
                </Link>
              </li>
            ))}
          </ul>
          <div className="mac-note">
            <h3>{h.features.macTitle}</h3>
            <p>{nb(h.features.macText)}</p>
            <p className="sec-cta">
              <Link className="text-link" href={`${guides}#developers`}>{h.features.macCta}</Link>
              <Link className="text-link" href={guides}>{h.features.cta}</Link>
            </p>
          </div>
        </div>
      </section>

      <section className="sec sec-ink switch" aria-labelledby="switch-title">
        <figure className="switch-photo">
          <Photo id="hands" alt="" sizes="100vw" />
        </figure>
        <div className="wrap switch-body">
          <h2 id="switch-title" className="sec-title">{nb(h.switch.title)}</h2>
          <p className="sec-lede">{nb(h.switch.lede)}</p>
          <table className="compare">
            <thead>
              <tr>
                <td />
                <th scope="col">{h.switch.cols[1]}</th>
                <th scope="col" className="semna">{h.switch.cols[2]}</th>
              </tr>
            </thead>
            <tbody>
              {h.switch.rows.map((r) => (
                <tr key={r[0]}>
                  <th scope="row">{r[0]}</th>
                  <td>{r[1]}</td>
                  <td className="semna">{r[2]}</td>
                </tr>
              ))}
            </tbody>
          </table>
          <p className="switch-note">{nb(h.switch.note)} {nb(t.independence)}</p>
          <p className="sec-cta">
            <Link className="btn btn-light" href={href(locale, "moldsign")}>{h.switch.cta}</Link>
          </p>
        </div>
      </section>

      <section className="sec sec-canvas" aria-labelledby="tokens-title">
        <div className="wrap tokens">
          <div className="tokens-head">
            <h2 id="tokens-title" className="sec-title">{h.tokens.title}</h2>
            <p className="sec-lede">{nb(h.tokens.lede)}</p>
          </div>
          <Compat locale={locale} />
          <p className="tokens-note">{nb(h.tokens.eid)}</p>
          <p className="sec-cta">
            <Link className="text-link" href={href(locale, "devices")}>{h.tokens.cta}</Link>
            <Link className="text-link" href={href(locale, "drivers")}>{h.tokens.ctaDrivers}</Link>
          </p>
        </div>
      </section>

      <section className="sec sec-paper" aria-labelledby="privacy-title">
        <div className="wrap privacy">
          <figure className="privacy-photo">
            <Photo id="linen" alt={h.privacy.photoAlt} sizes="(min-width: 1024px) 34vw, 100vw" />
          </figure>
          <div className="privacy-body">
            <h2 id="privacy-title" className="sec-title">{nb(h.privacy.title)}</h2>
            <p className="sec-lede">{nb(h.privacy.text)}</p>
            <dl className="ledger">
              {h.privacy.rows.map((r) => (
                <div key={r.what}>
                  <dt>{r.what}</dt>
                  <dd><span>{nb(r.where)}</span> {nb(r.why)}</dd>
                </div>
              ))}
            </dl>
            <p className="sec-cta">
              <Link className="text-link" href={href(locale, "privacy")}>{h.privacy.cta}</Link>
              <Link className="text-link" href={href(locale, "security")}>{h.privacy.ctaSecurity}</Link>
            </p>
          </div>
        </div>
      </section>

      <section className="sec sec-canvas" aria-label={`${h.legal.title}. ${h.open.title}`}>
        <div className="wrap spread">
          <div>
            <h2 className="spread-title">{nb(h.legal.title)}</h2>
            <p>{nb(h.legal.text)}</p>
            <p className="sec-cta"><Link className="text-link" href={href(locale, "signature")}>{h.legal.cta}</Link></p>
          </div>
          <div>
            <h2 className="spread-title">{nb(h.open.title)}</h2>
            <p>{nb(h.open.text)}</p>
            <pre className="cmd"><code>shasum -a 256 Semna.dmg</code></pre>
            <p className="sec-cta">
              <Link className="text-link" href={href(locale, "opensource")}>{h.open.cta}</Link>
              <a className="text-link" href={SITE.repo} rel="noopener">{h.open.ctaRepo}</a>
            </p>
          </div>
        </div>
      </section>

      <section className="sec sec-paper closing" aria-labelledby="closing-title">
        <div className="wrap closing-grid">
          <figure className="closing-photo">
            <Photo id="pen" alt={h.closing.photoAlt} sizes="(min-width: 1024px) 50vw, 100vw" />
          </figure>
          <div className="closing-body">
            <h2 id="closing-title" className="sec-title">{release ? h.closing.titleReady : h.closing.title}</h2>
            <p>{release ? h.closing.textReady : h.closing.text}</p>
            <Download locale={locale} compact />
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
