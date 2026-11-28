import Link from "next/link";
import type { ReactNode } from "react";
import type { Locale } from "@/content/types";
import { resolveRoute } from "@/lib/content";

/**
 * Renders the inline subset used in content: **bold**, `code`, [label](https://...), [label](mailto:...),
 * [label](@route). Unknown @routes render as plain text so a typo never ships a broken link.
 */
export function Inline({ text, locale }: { text: string; locale: Locale }) {
  return <>{parse(text, locale)}</>;
}

/** Keeps hyphenated words such as "PDF-uri", "Mac-ul" or "USB-токен" on one line (word joiner after the hyphen). */
export const nb = (s: string) => s.replace(/(\p{L})-(\p{L})/gu, "$1-\u2060$2");

const TOKEN = /(\*\*[^*]+\*\*|`[^`]+`|\[[^\]]+\]\([^)\s]+\))/g;

function parse(text: string, locale: Locale): ReactNode[] {
  const out: ReactNode[] = [];
  let last = 0;
  let i = 0;
  for (const m of text.matchAll(TOKEN)) {
    const idx = m.index ?? 0;
    if (idx > last) out.push(nb(text.slice(last, idx)));
    const tok = m[0];
    const key = `t${i++}`;
    if (tok.startsWith("**")) out.push(<strong key={key}>{parse(tok.slice(2, -2), locale)}</strong>);
    else if (tok.startsWith("`")) out.push(<code key={key}>{tok.slice(1, -1)}</code>);
    else {
      const mm = /^\[([^\]]+)\]\(([^)\s]+)\)$/.exec(tok);
      if (mm) {
        const [, label, target] = mm;
        if (target.startsWith("@")) {
          const r = resolveRoute(locale, target);
          out.push(r ? <Link key={key} href={r.href}>{parse(label, locale)}</Link> : <span key={key}>{label}</span>);
        } else {
          const external = /^https?:/.test(target);
          out.push(
            <a key={key} href={target} {...(external ? { rel: "noopener" } : {})}>
              {parse(label, locale)}
            </a>,
          );
        }
      } else out.push(tok);
    }
    last = idx + tok.length;
  }
  if (last < text.length) out.push(nb(text.slice(last)));
  return out;
}

/** Plain text version for JSON-LD and meta tags. */
export function plain(text: string): string {
  return text
    .replace(/\*\*([^*]+)\*\*/g, "$1")
    .replace(/`([^`]+)`/g, "$1")
    .replace(/\[([^\]]+)\]\([^)\s]+\)/g, "$1");
}
