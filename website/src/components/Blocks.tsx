import type { Block, Locale } from "@/content/types";
import { getDict } from "@/i18n";
import { CopyButton } from "./CopyButton";
import { DriverCard } from "./DriverCard";
import { Info, TriangleAlert } from "lucide-react";
import { Inline } from "./Inline";

/** A real app screenshot, light or dark with the reader's system, in the page's interface language where we have it. */
function AppShot({ state, alt, caption, locale }: { state: string; alt: string; caption?: string; locale: Locale }) {
  const lang = locale === "ro" ? "ro" : "en";
  const set = (scheme: string, ext: string) => `/img/app/${state}-${lang}-${scheme}-960.${ext} 960w, /img/app/${state}-${lang}-${scheme}-1600.${ext} 1600w`;
  const sizes = "(min-width: 1100px) 736px, calc(100vw - 40px)";
  return (
    <figure className="shot">
      <picture>
        <source media="(prefers-color-scheme: dark)" type="image/avif" srcSet={set("dark", "avif")} sizes={sizes} />
        <source media="(prefers-color-scheme: dark)" type="image/webp" srcSet={set("dark", "webp")} sizes={sizes} />
        <source type="image/avif" srcSet={set("light", "avif")} sizes={sizes} />
        <img src={`/img/app/${state}-${lang}-light-960.webp`} srcSet={set("light", "webp")} sizes={sizes} alt={alt} width={2240} height={1520} loading="lazy" decoding="async" />
      </picture>
      {caption && <figcaption><Inline text={caption} locale={locale} /></figcaption>}
    </figure>
  );
}

export function Blocks({ blocks, locale }: { blocks: Block[]; locale: Locale }) {
  const t = getDict(locale).article;
  return (
    <>
      {blocks.map((b, i) => {
        switch (b.t) {
          case "p":
            return <p key={i}><Inline text={b.text} locale={locale} /></p>;
          case "list":
            return <ul key={i}>{b.items.map((it, j) => <li key={j}><Inline text={it} locale={locale} /></li>)}</ul>;
          case "steps":
            return <ol key={i} className="steps-list">{b.items.map((it, j) => <li key={j}><Inline text={it} locale={locale} /></li>)}</ol>;
          case "code":
            return (
              <div key={i} className="codeblock">
                <pre><code>{b.text}</code></pre>
                <CopyButton text={b.text} label={t.copy} done={t.copied} />
              </div>
            );
          case "error":
            return (
              <figure key={i} className="err" style={{ marginInline: 0 }}>
                <small>{b.source ? `${t.errorShown}: ${b.source}` : t.errorShown}</small>
                <q>{b.text}</q>
              </figure>
            );
          case "note":
            return (
              <div key={i} className={`callout${b.tone === "caution" ? " caution" : ""}`}>
                {b.tone === "caution" ? <TriangleAlert size={20} aria-hidden="true" /> : <Info size={20} aria-hidden="true" />}
                <p><Inline text={b.text} locale={locale} /></p>
              </div>
            );
          case "driver":
            return <DriverCard key={i} device={b.device} locale={locale} />;
          case "shot":
            return <AppShot key={i} state={b.state} alt={b.alt} caption={b.caption} locale={locale} />;
          default:
            return null;
        }
      })}
    </>
  );
}
