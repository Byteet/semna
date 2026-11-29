import type { Block, Locale } from "@/content/types";
import { getDict } from "@/i18n";
import { CopyButton } from "./CopyButton";
import { DriverCard } from "./DriverCard";
import { Info, TriangleAlert } from "lucide-react";
import { Inline } from "./Inline";
import { AppShot } from "./Media";

function Shot({ state, alt, caption, locale }: { state: string; alt: string; caption?: string; locale: Locale }) {
  return (
    <figure className="shot">
      <AppShot state={state} alt={alt} locale={locale} />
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
            return <Shot key={i} state={b.state} alt={b.alt} caption={b.caption} locale={locale} />;
          default:
            return null;
        }
      })}
    </>
  );
}
