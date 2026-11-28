import { useId } from "react";
import { MARK } from "./brand/geometry";

type Props = {
  /**
   * tile: the app icon flattened (charcoal plate, red token, gold plug), for the header and footer.
   * glyph: the token alone in colour. mono: the token silhouette in currentColor, for faint watermarks.
   */
  tone?: "tile" | "glyph" | "mono";
  className?: string;
  /** Lets CSS move the token in and out of its plate (class "tok"). */
  animated?: boolean;
  title?: string;
  /** Full detail (contact holes, cross-stitch band) for large sizes. Small sizes use the simplified band. */
  detail?: boolean;
};

/** The Semna mark from scripts/gen-brand.mjs: a USB signing token with an embroidered band, as on the sleeve of an ie. */
export function Mark({ tone = "tile", className, animated, title, detail = false }: Props) {
  const id = useId().replace(/[^a-zA-Z0-9]/g, "");
  const viewBox = tone === "tile" ? "100 100 824 824" : (detail ? MARK.glyph : MARK.small.glyph).join(" ");
  const label = { role: title ? "img" : undefined, "aria-hidden": title ? undefined : true, "aria-label": title } as const;

  if (tone === "mono") {
    const g = detail ? MARK : MARK.small;
    return (
      <svg viewBox={viewBox} className={className} {...label}>
        <g fill="currentColor"><path d={g.plug} /><path d={g.body} /></g>
      </svg>
    );
  }

  return (
    <svg viewBox={viewBox} className={className} {...label}>
      <defs>
        <clipPath id={`b${id}`}><path d={detail ? MARK.body : MARK.small.body} /></clipPath>
        {detail && (
          <mask id={`h${id}`} maskUnits="userSpaceOnUse" x="0" y="0" width="1024" height="1024">
            <rect width="1024" height="1024" fill="#fff" />
            {MARK.holes.map((h) => <path key={h} d={h} fill="#000" />)}
          </mask>
        )}
      </defs>
      {tone === "tile" && <path d={MARK.plate} fill="var(--mark-plate, #1D1B1B)" />}
      <g className={animated ? "tok" : undefined}>
        {detail ? (
          <>
            <path d={MARK.plug} fill="#C99A2E" mask={`url(#h${id})`} />
            <path d={MARK.body} fill="#A3262A" />
            <g clipPath={`url(#b${id})`}>
              <path d={MARK.band.stripe} fill="#7E1C20" />
              <g fill="none" strokeWidth={MARK.band.stitch} strokeLinecap="round">
                <path d={MARK.band.G} stroke="#C99A2E" />
                <path d={MARK.band.L} stroke="#F3EEE4" />
                <path d={MARK.band.R} stroke="#BE3A40" />
              </g>
            </g>
          </>
        ) : (
          <>
            <path d={MARK.small.plug} fill="#C99A2E" />
            <path d={MARK.small.body} fill="#A3262A" />
            <g clipPath={`url(#b${id})`}>
              <path d={MARK.small.band.gold} fill="#C99A2E" />
              <path d={MARK.small.band.linen} fill="#F3EEE4" />
            </g>
          </>
        )}
      </g>
    </svg>
  );
}

/** The token silhouette, used large and faint on charcoal grounds. */
export function Watermark({ className }: { className?: string }) {
  return <Mark tone="mono" detail className={className} />;
}
