import { createHash } from "node:crypto";
import { existsSync, readFileSync } from "node:fs";
import path from "node:path";
import type { CSSProperties } from "react";
import type { Locale } from "@/content/types";
import CROPS from "@/data/app-crops.json";
import WINDOWS from "@/data/app-windows.json";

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
const published = (url: string) => existsSync(path.join(process.cwd(), "public", url));

/** The capture is the window at 2x with its own rounded corners, 2360 x 1560. */
export const SHOT_W = 2360;
export const SHOT_H = 1560;

/**
 * A real app screenshot from public/img/app (scripts/cut-app-shots.mjs). Romanian pages show the Romanian
 * interface, the others the English one, light or dark following the reader's system. Captures are referenced
 * by state name, so new captures replace these by file name without touching the pages. A capture that has no
 * dark version (see BROKEN in scripts/app-captures.mjs) shows the light one in both appearances.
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
  const file = (scheme: string, w: number, ext: string) => `/img/app/${state}-${lang}-${scheme}-${w}.${ext}`;
  const set = (scheme: string, ext: string) => `${v(file(scheme, 960, ext))} 960w, ${v(file(scheme, 1600, ext))} 1600w`;
  const dark = published(file("dark", 960, "webp"));
  return (
    <picture className={className}>
      {dark && <source media="(prefers-color-scheme: dark)" type="image/avif" srcSet={set("dark", "avif")} sizes={sizes} />}
      {dark && <source media="(prefers-color-scheme: dark)" type="image/webp" srcSet={set("dark", "webp")} sizes={sizes} />}
      <source type="image/avif" srcSet={set("light", "avif")} sizes={sizes} />
      <img
        className="app-img"
        src={v(file("light", 960, "webp"))}
        srcSet={set("light", "webp")}
        sizes={sizes}
        alt={alt}
        width={SHOT_W}
        height={SHOT_H}
        loading={eager ? "eager" : "lazy"}
        fetchPriority={eager ? "high" : undefined}
        decoding="async"
      />
    </picture>
  );
}

export type CropName = keyof typeof CROPS;

/**
 * A close-up of the real app (scripts/cut-app-crops.mjs): the token card, the format options, the signing stages and
 * so on, in the reader's language and appearance. The frame takes the app surface colour sampled at the crop's
 * corner (--crop-bg), so the close-up reads as a piece of the window rather than a picture pasted on the page.
 */
export function AppCrop({ name, alt, locale, sizes, className }: { name: CropName; alt: string; locale: Locale; sizes: string; className?: string }) {
  const c = CROPS[name];
  const lang = locale === "ro" ? "ro" : "en";
  const bg = c.bg as Record<string, string>;
  const dark = Boolean(bg[`${lang}-dark`]);
  const set = (scheme: string, ext: string) => c.widths.map((w) => `${v(`/img/app/crop-${name}-${lang}-${scheme}-${w}.${ext}`)} ${w}w`).join(", ");
  const style = { "--crop-bg": bg[`${lang}-light`], "--crop-bg-dark": bg[`${lang}-${dark ? "dark" : "light"}`], aspectRatio: `${c.w} / ${c.h}` } as CSSProperties;
  return (
    <picture className={`crop${className ? ` ${className}` : ""}`} style={style} data-scheme={dark ? undefined : "light"}>
      {dark && <source media="(prefers-color-scheme: dark)" type="image/avif" srcSet={set("dark", "avif")} sizes={sizes} />}
      {dark && <source media="(prefers-color-scheme: dark)" type="image/webp" srcSet={set("dark", "webp")} sizes={sizes} />}
      <source type="image/avif" srcSet={set("light", "avif")} sizes={sizes} />
      <img
        src={v(`/img/app/crop-${name}-${lang}-light-${c.widths[0]}.webp`)}
        srcSet={set("light", "webp")}
        sizes={sizes}
        alt={alt}
        width={c.w}
        height={c.h}
        loading="lazy"
        decoding="async"
      />
    </picture>
  );
}

/** Image sources of a capture for client components (the walkthrough), with the same versioning as AppShot. */
export type ShotSources = { src: string; webp: string; avif: string; darkWebp?: string; darkAvif?: string };
export function shotPublished(state: string, locale: Locale): boolean {
  return published(`/img/app/${state}-${locale === "ro" ? "ro" : "en"}-light-960.webp`);
}
export function shotSources(state: string, locale: Locale): ShotSources {
  const lang = locale === "ro" ? "ro" : "en";
  const file = (scheme: string, w: number, ext: string) => `/img/app/${state}-${lang}-${scheme}-${w}.${ext}`;
  const set = (scheme: string, ext: string) => `${v(file(scheme, 960, ext))} 960w, ${v(file(scheme, 1600, ext))} 1600w`;
  const dark = published(file("dark", 960, "webp"));
  return {
    src: v(file("light", 960, "webp")),
    webp: set("light", "webp"),
    avif: set("light", "avif"),
    ...(dark ? { darkWebp: set("dark", "webp"), darkAvif: set("dark", "avif") } : {}),
  };
}

/** A separate window capture (WINDOWS in scripts/app-captures.mjs): its sources and its size at 2x. */
export type WindowSources = ShotSources & { w: number; h: number };
export function windowSources(state: string, locale: Locale): WindowSources | null {
  const lang = locale === "ro" ? "ro" : "en";
  const dims = (WINDOWS as Record<string, Record<string, number[]>>)[state];
  const light = dims?.[`${lang}-light`];
  if (!light) return null;
  const [w, h] = light;
  const file = (scheme: string, size: string, ext: string) => `/img/app/${state}-${lang}-${scheme}-${size}.${ext}`;
  const set = (scheme: string, ext: string) => {
    const [dw] = dims[`${lang}-${scheme}`];
    return `${v(file(scheme, "sm", ext))} ${Math.round(dw / 2)}w, ${v(file(scheme, "lg", ext))} ${dw}w`;
  };
  const dark = Boolean(dims[`${lang}-dark`]);
  return {
    w, h,
    src: v(file("light", "sm", "webp")),
    webp: set("light", "webp"),
    avif: set("light", "avif"),
    ...(dark ? { darkWebp: set("dark", "webp"), darkAvif: set("dark", "avif") } : {}),
  };
}
