import { useId } from "react";
import { MARK } from "./brand/geometry";

type Props = {
  /**
   * tile: the app icon flattened (linen plate with a hairline edge), for the header and footer.
   * glyph: thread and needle alone, for light grounds. mono: the same in currentColor, for faint watermarks.
   */
  tone?: "tile" | "glyph" | "mono";
  className?: string;
  /** Lets CSS write the thread in (class "sig", stroke-dashoffset 1 to 0). */
  animated?: boolean;
  title?: string;
  /** Full detail (stitched knot, slim thread, two loops) for large sizes. Small sizes use the simplified mark. */
  detail?: boolean;
};

const RED = "#A3262A";
const GOLD = "#C99A2E";

/** The Semna mark from scripts/gen-brand.mjs: a crimson thread signed from a stitched rhombus through a gold needle. */
export function Mark({ tone = "tile", className, animated, title, detail = false }: Props) {
  const id = useId().replace(/[^a-zA-Z0-9]/g, "");
  const g = detail ? MARK.full : MARK.small;
  const viewBox = tone === "tile" ? "100 100 824 824" : g.glyph.join(" ");
  const label = { role: title ? "img" : undefined, "aria-hidden": title ? undefined : true, "aria-label": title } as const;
  const mono = tone === "mono";
  const red = mono ? "currentColor" : RED;
  const gold = mono ? "currentColor" : `url(#n${id})`;
  const knot = g.knot as { red?: string; gold?: string; redStitches?: string; goldStitches?: string; stitch?: number };

  return (
    <svg viewBox={viewBox} className={className} {...label}>
      {!mono && (
        <defs>
          <linearGradient id={`n${id}`} x1="0" y1="0" x2="1" y2="1">
            <stop offset="0" stopColor="#EBCB72" />
            <stop offset="1" stopColor="#A97D1C" />
          </linearGradient>
        </defs>
      )}
      {/* The hairline is thicker in the small variant so the linen plate keeps its edge on a linen page. */}
      {tone === "tile" && <path d={MARK.plate} fill="#FAF7F1" stroke="#1D1B1B" strokeOpacity={detail ? 0.14 : 0.2} strokeWidth={detail ? 12 : 30} />}
      {/* On the plate the mark is scaled into the safe area (gen-brand.mjs PLATE_FIT), clear of the corners. */}
      <g transform={tone === "tile" ? g.fit : undefined}>
      <path
        className={animated ? "sig" : undefined}
        d={g.thread}
        fill="none"
        stroke={red}
        strokeWidth={g.width}
        strokeLinecap="round"
        strokeLinejoin="round"
        pathLength={animated ? 1 : undefined}
      />
      <path d={`${g.needle} ${g.eye}`} fill={gold} fillRule="evenodd" />
      {knot.redStitches ? (
        <g fill="none" strokeLinecap="round" strokeWidth={knot.stitch}>
          <path d={knot.redStitches} stroke={red} />
          <path d={knot.goldStitches} stroke={mono ? "currentColor" : GOLD} />
        </g>
      ) : (
        <>
          <path d={knot.red} fill={red} />
          <path d={knot.gold} fill={mono ? "currentColor" : GOLD} />
        </>
      )}
      </g>
    </svg>
  );
}

/** The mark as a faint silhouette on charcoal grounds. */
export function Watermark({ className }: { className?: string }) {
  return <Mark tone="mono" detail className={className} />;
}
