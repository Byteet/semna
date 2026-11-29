import { createHash } from "node:crypto";
import { readFileSync } from "node:fs";
import path from "node:path";
import type { Locale } from "@/content/types";

/**
 * `/img/...?v=<content hash>`: images are cached for a week, and new captures keep their file names, so the
 * hash makes browsers fetch a picture again as soon as it changes. Runs at build time (static export).
 */
const versions = new Map<string, string>();
function v(url: string): string {
  let h = versions.get(url);
  if (h === undefined) {
    try {
      h = createHash("sha256").update(readFileSync(path.join(process.cwd(), "public", url))).digest("hex").slice(0, 10);
    } catch {
      h = "";
    }
    versions.set(url, h);
  }
  return h ? `${url}?v=${h}` : url;
}

/**
 * A real app screenshot from public/img/app (scripts/cut-app-shots.mjs). Romanian pages show the Romanian
 * interface, the others the English one, light or dark following the reader's system. Captures are referenced
 * by state name, so new captures replace these by file name without touching the pages.
 */
export function AppShot({
  state, alt, locale, sizes = "(min-width: 1100px) 736px, calc(100vw - 40px)", eager = false, className,
}: {
  state: string;
  alt: string;
  locale: Locale;
  sizes?: string;
  eager?: boolean;
  className?: string;
}) {
  const lang = locale === "ro" ? "ro" : "en";
  const set = (scheme: string, ext: string) => `${v(`/img/app/${state}-${lang}-${scheme}-960.${ext}`)} 960w, ${v(`/img/app/${state}-${lang}-${scheme}-1600.${ext}`)} 1600w`;
  return (
    <picture className={className}>
      <source media="(prefers-color-scheme: dark)" type="image/avif" srcSet={set("dark", "avif")} sizes={sizes} />
      <source media="(prefers-color-scheme: dark)" type="image/webp" srcSet={set("dark", "webp")} sizes={sizes} />
      <source type="image/avif" srcSet={set("light", "avif")} sizes={sizes} />
      <img
        className="app-img"
        src={v(`/img/app/${state}-${lang}-light-960.webp`)}
        srcSet={set("light", "webp")}
        sizes={sizes}
        alt={alt}
        width={2240}
        height={1520}
        loading={eager ? "eager" : "lazy"}
        fetchPriority={eager ? "high" : undefined}
        decoding="async"
      />
    </picture>
  );
}

/** Editorial photographs in public/img/photo, cut to 640, 1080 and 1600 px in AVIF and WebP. */
const PHOTOS = {
  desk: { w: 1792, h: 2240, max: 1600, blur: "UklGRlwAAABXRUJQVlA4IFAAAACwAwCdASoQABQAPu1iqk2ppaQiMAgBMB2JZwCw7BhyhAfdgxqCAAD+tfM4BAS9UGPcVdyywZLh1T4pIKaz1GPttidO5yRr/Qcqk0Kv0AAAAA==" },
  hands: { w: 2048, h: 1360, max: 1600, blur: "UklGRkQAAABXRUJQVlA4IDgAAABwAQCdASoQAAsAA4BaJQBOgAq//AD+zbYTB8BnJGBJIhDBU8LAvGOfWUJAUAe3Z/XAghYI2TRAAA==" },
  linen: { w: 1792, h: 2240, max: 1600, blur: "UklGRmQAAABXRUJQVlA4IFgAAAAQBACdASoQABQAPu1kqk4ppaQiMAgBMB2JYwCdMoAB9TMKGWSBhAdeWAD+t4XQdfDfJpSGUQSk5i/uIvxWIzmze9zV+1aBLiafusstFZxBUaEQLUXgAAAA" },
  pen: { w: 2048, h: 1360, max: 1600, blur: "UklGRkQAAABXRUJQVlA4IDgAAADwAQCdASoQAAsAA4BaJQBOgCFq6VxnkAAA/tvqDizI/0I1Kz7/UEbeFD9fMsGltyKtw358i+gAAA==" },
} as const;
export type PhotoId = keyof typeof PHOTOS;

export function Photo({ id, alt, sizes, eager = false, className }: { id: PhotoId; alt: string; sizes: string; eager?: boolean; className?: string }) {
  const p = PHOTOS[id];
  const set = (ext: string) => [640, 1080, 1600].map((w) => `${v(`/img/photo/${id}-${w}.${ext}`)} ${w}w`).join(", ");
  return (
    <picture className={className}>
      <source type="image/avif" srcSet={set("avif")} sizes={sizes} />
      <img
        src={v(`/img/photo/${id}-1080.webp`)}
        srcSet={set("webp")}
        sizes={sizes}
        alt={alt}
        width={p.w}
        height={p.h}
        loading={eager ? "eager" : "lazy"}
        fetchPriority={eager ? "high" : undefined}
        decoding="async"
        style={{ backgroundImage: `url(data:image/webp;base64,${p.blur})`, backgroundSize: "cover" }}
      />
    </picture>
  );
}
