import { MARK } from "./brand/geometry";

type Props = {
  /** ink: indigo seal with a cream stroke (light grounds). cream: cream seal with an ink stroke (dark grounds). */
  tone?: "ink" | "cream" | "mono";
  className?: string;
  /** Lets CSS redraw the signature (stroke-dashoffset 1 to 0). */
  animated?: boolean;
  title?: string;
};

/** The Semna mark, generated from the app's own geometry: scalloped seal, signature stroke, wax dot. */
export function Mark({ tone = "ink", className, animated, title }: Props) {
  const seal = tone === "ink" ? "var(--mark-seal, #23287A)" : tone === "cream" ? "#F8F5EF" : "currentColor";
  const line = tone === "ink" ? "#F8F5EF" : tone === "cream" ? "#1B1F5C" : "transparent";
  const wax = tone === "ink" ? "#FF7A5C" : "#D84329";
  return (
    <svg viewBox="0 0 100 100" className={className} role={title ? "img" : undefined} aria-hidden={title ? undefined : true} aria-label={title}>
      <path d={MARK.ring} fill={seal} />
      {tone !== "mono" && (
        <path
          className={animated ? "sig" : undefined}
          d={MARK.stroke}
          fill="none"
          stroke={line}
          strokeWidth={MARK.strokeWidth}
          strokeLinecap="round"
          strokeLinejoin="round"
          pathLength={1}
          strokeDasharray={animated ? 1 : undefined}
        />
      )}
      {tone !== "mono" && <circle cx={MARK.dot.cx} cy={MARK.dot.cy} r={MARK.dot.r} fill={wax} />}
    </svg>
  );
}

/** The seal outline alone, used large and faint as a watermark on ink grounds. */
export function Seal({ className }: { className?: string }) {
  return (
    <svg viewBox="0 0 100 100" className={className} aria-hidden="true">
      <path d={MARK.ring} fill="#F8F5EF" />
    </svg>
  );
}
