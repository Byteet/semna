/** Renders a cross-stitch grid (R red, G gold, L linen, . bare) as X stitches, one cell per character. */
const COLOURS: Record<string, string> = { R: "#B8343A", G: "#C99A2E", L: "#F3EEE4" };

function paths(grid: readonly string[], cell: number) {
  const out: Record<string, string> = {};
  const pad = cell * 0.18;
  const q = (n: number) => Math.round(n * 100) / 100;
  grid.forEach((row, j) => {
    for (let i = 0; i < row.length; i++) {
      const ch = row[i];
      if (ch === ".") continue;
      const x = i * cell, y = j * cell;
      out[ch] = (out[ch] ?? "") +
        `M${q(x + pad)} ${q(y + pad)}L${q(x + cell - pad)} ${q(y + cell - pad)}M${q(x + cell - pad)} ${q(y + pad)}L${q(x + pad)} ${q(y + cell - pad)}`;
    }
  });
  return out;
}

export function Stitches({ grid, className, colours = COLOURS }: { grid: readonly string[]; className?: string; colours?: Record<string, string> }) {
  const cell = 10;
  const p = paths(grid, cell);
  return (
    <svg className={className} viewBox={`0 0 ${grid[0].length * cell} ${grid.length * cell}`} preserveAspectRatio="xMinYMid meet" aria-hidden="true">
      {Object.entries(p).map(([k, d]) => (
        <path key={k} d={d} fill="none" stroke={colours[k]} strokeWidth={cell * 0.28} strokeLinecap="round" />
      ))}
    </svg>
  );
}
