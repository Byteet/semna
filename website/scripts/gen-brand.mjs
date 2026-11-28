/**
 * The Semna mark: a USB signing token in embroidery red with a gold plug, crossed by a stitched band like
 * the sleeve band (altiță) of the Moldovan ie. Charcoal plate. One geometry (1024 px icon grid) drives
 * every output:
 *
 *   ../docs/assets/icon.svg            full app icon source (1024, macOS grid, depth, cross-stitch band)
 *   ../docs/assets/icon-small.svg      simplified icon for 16 and 32 px (bigger token, solid band, one rhombus)
 *   src/components/brand/geometry.ts   paths for the React mark
 *   public/brand/mark.svg              token glyph in colour (light or dark grounds)
 *   public/brand/mark-tile.svg         flat tile (charcoal squircle + token)
 *   public/brand/stitch.svg            the stitched band as a repeating tile for dividers
 *   public/favicon.svg                 flat tile, small-size geometry
 *
 * Run: node scripts/gen-brand.mjs, then node scripts/build-icons.mjs for the rasters and AppIcon.icns.
 */
import { mkdirSync, writeFileSync } from "node:fs";

export const C = {
  charcoal: "#1D1B1B",
  plateTop: "#353030",
  plateBottom: "#121010",
  red: "#A3262A",
  redHi: "#BE3A40",
  redLo: "#7E1C20",
  gold: "#C99A2E",
  goldHi: "#E8C566",
  goldLo: "#A97D1C",
  linen: "#F3EEE4",
};

const r = (n) => Math.round(n * 10) / 10;

/** Apple style continuous corner plate: a superellipse, n = 5, centred in the 1024 grid. */
function squircle(cx = 512, cy = 512, a = 412, n = 5, steps = 240) {
  const pts = [];
  for (let i = 0; i < steps; i++) {
    const t = (i / steps) * 2 * Math.PI;
    const c = Math.cos(t), s = Math.sin(t);
    pts.push(`${r(cx + a * Math.sign(c) * Math.abs(c) ** (2 / n))} ${r(cy + a * Math.sign(s) * Math.abs(s) ** (2 / n))}`);
  }
  return `M${pts.join("L")}Z`;
}

const rrect = (x, y, w, h, rad) =>
  `M${r(x + rad)} ${r(y)}H${r(x + w - rad)}A${r(rad)} ${r(rad)} 0 0 1 ${r(x + w)} ${r(y + rad)}V${r(y + h - rad)}A${r(rad)} ${r(rad)} 0 0 1 ${r(x + w - rad)} ${r(y + h)}` +
  `H${r(x + rad)}A${r(rad)} ${r(rad)} 0 0 1 ${r(x)} ${r(y + h - rad)}V${r(y + rad)}A${r(rad)} ${r(rad)} 0 0 1 ${r(x + rad)} ${r(y)}Z`;

/**
 * The band pattern, one character per stitch: G gold, L linen, R red, . empty. Rhombus (romb) motifs
 * with a red heart, small linen crosses between them, dotted borders above and below.
 */
const BAND = [
  "G.G.G.G.G.G.G",
  ".............",
  "......G......",
  ".L...G.G...L.",
  "LLL.G.R.G.LLL",
  ".L...G.G...L.",
  "......G......",
  ".............",
  "G.G.G.G.G.G.G",
];

/**
 * The shared motifs (docs/brand.md, "Cross-stitch"). One character per stitch on a square grid:
 * R red, G gold, L linen, . bare cloth. The app's token card and the site draw from these same grids.
 */
export const MOTIFS = {
  romb: ["...G...", "..G.G..", ".G.R.G.", "G.RRR.G", ".G.R.G.", "..G.G..", "...G..."],
  star: ["R...R...R", ".R..R..R.", "..R.R.R..", "...RRR...", "RRRRGRRRR", "...RRR...", "..R.R.R..", ".R..R..R.", "R...R...R"],
  cross: [".G.", "GGG", ".G."],
};

/** An altiță: motifs side by side on a common centre line, a dotted gold border above and below. */
function altita(sequence, gap = 2) {
  const h = Math.max(...sequence.map((m) => MOTIFS[m].length));
  const cols = [];
  sequence.forEach((m, n) => {
    const g = MOTIFS[m], off = (h - g.length) / 2;
    for (let i = 0; i < g[0].length; i++) cols.push(Array.from({ length: h }, (_, j) => (j >= off && j < off + g.length ? g[j - off][i] : ".")));
    if (n < sequence.length - 1) for (let k = 0; k < gap; k++) cols.push(Array(h).fill("."));
  });
  const w = cols.length;
  const rows = Array.from({ length: h }, (_, j) => cols.map((c) => c[j]).join(""));
  const border = Array.from({ length: w }, (_, i) => (i % 2 ? "." : "G")).join("");
  const bare = ".".repeat(w);
  return [border, bare, ...rows, bare, border];
}
export const ALTITA = altita(["romb", "cross", "star", "cross", "romb", "cross", "star", "cross", "romb", "cross", "star", "cross", "romb"]);

/** One X stitch per cell, as two strokes. Returns path data grouped by colour key. */
function stitches(grid, x0, y0, cell) {
  const out = {};
  const pad = cell * 0.18;
  grid.forEach((row, j) =>
    [...row].forEach((ch, i) => {
      if (ch === ".") return;
      const x = x0 + i * cell, y = y0 + j * cell;
      (out[ch] ||= []).push(`M${r(x + pad)} ${r(y + pad)}L${r(x + cell - pad)} ${r(y + cell - pad)}M${r(x + cell - pad)} ${r(y + pad)}L${r(x + pad)} ${r(y + cell - pad)}`);
    }),
  );
  return Object.fromEntries(Object.entries(out).map(([k, v]) => [k, v.join("")]));
}

/** Token geometry in the 1024 grid. `small` is the simplified version for 16 and 32 px. */
function token(small = false) {
  const k = small ? 1.18 : 1;
  const cx = 512;
  const bw = 320 * k, bh = 440 * k;
  const bx = cx - bw / 2, by = 512 - bh / 2 + 66 * k;
  const pw = 168 * k, ph = 168 * k;
  const px = cx - pw / 2, py = by - ph + 30 * k;
  const body = rrect(bx, by, bw, bh, 78 * k);
  const plug = rrect(px, py, pw, ph, 20 * k);
  const hole = 38 * k, gap = 24 * k;
  const holes = small ? [] : [rrect(cx - gap / 2 - hole, py + 44 * k, hole, hole, 6), rrect(cx + gap / 2, py + 44 * k, hole, hole, 6)];
  const bandMid = by + bh * 0.54;
  let band;
  if (small) {
    // A solid gold band with one linen rhombus: survives 16 px.
    const h = 112 * k, d = 46 * k;
    band = {
      gold: rrect(bx, bandMid - h / 2, bw, h, 0),
      linen: `M${r(cx)} ${r(bandMid - d)}L${r(cx + d)} ${r(bandMid)}L${r(cx)} ${r(bandMid + d)}L${r(cx - d)} ${r(bandMid)}Z`,
    };
  } else {
    const cell = bw / BAND[0].length;
    const top = bandMid - (cell * BAND.length) / 2;
    const s = stitches(BAND, bx, top, cell);
    band = { G: s.G, L: s.L, R: s.R, stitch: r(cell * 0.3), stripe: rrect(bx, top - cell * 0.35, bw, cell * (BAND.length + 0.7), 0) };
  }
  return { body, plug, holes, band, box: { bx, by, bw, bh, px, py, pw, ph } };
}

function bandMarkup(t, small) {
  if (small) return `<path d="${t.band.gold}" fill="${C.gold}"/><path d="${t.band.linen}" fill="${C.linen}"/>`;
  const st = (d, c) => (d ? `<path d="${d}" fill="none" stroke="${c}" stroke-width="${t.band.stitch}" stroke-linecap="round"/>` : "");
  return `<path d="${t.band.stripe}" fill="${C.redLo}"/>` + st(t.band.G, C.gold) + st(t.band.L, C.linen) + st(t.band.R, C.redHi);
}

const holeMask = (t, id) =>
  `<mask id="${id}" maskUnits="userSpaceOnUse" x="0" y="0" width="1024" height="1024"><rect width="1024" height="1024" fill="#fff"/>${t.holes.map((h) => `<path d="${h}" fill="#000"/>`).join("")}</mask>`;

function iconSvg(small = false) {
  const t = token(small);
  const plate = squircle();
  const { by, bh, py } = t.box;
  return `<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">
  <title>Semna</title>
  <defs>
    <linearGradient id="plate" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="${C.plateTop}"/>
      <stop offset="1" stop-color="${C.plateBottom}"/>
    </linearGradient>
    <radialGradient id="glow" cx="0.3" cy="0.1" r="0.8">
      <stop offset="0" stop-color="#FFF6E8" stop-opacity="0.09"/>
      <stop offset="1" stop-color="#FFF6E8" stop-opacity="0"/>
    </radialGradient>
    <linearGradient id="rim" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#FFFFFF" stop-opacity="0.2"/>
      <stop offset="0.35" stop-color="#FFFFFF" stop-opacity="0.03"/>
      <stop offset="1" stop-color="#000000" stop-opacity="0.25"/>
    </linearGradient>
    <linearGradient id="body" x1="0" y1="${r(by)}" x2="0" y2="${r(by + bh)}" gradientUnits="userSpaceOnUse">
      <stop offset="0" stop-color="${C.redHi}"/>
      <stop offset="0.5" stop-color="${C.red}"/>
      <stop offset="1" stop-color="${C.redLo}"/>
    </linearGradient>
    <linearGradient id="plug" x1="0" y1="${r(py)}" x2="0" y2="${r(by)}" gradientUnits="userSpaceOnUse">
      <stop offset="0" stop-color="${C.goldHi}"/>
      <stop offset="1" stop-color="${C.goldLo}"/>
    </linearGradient>
    <linearGradient id="sheen" x1="0" y1="0" x2="1" y2="0">
      <stop offset="0" stop-color="#FFFFFF" stop-opacity="0.22"/>
      <stop offset="0.16" stop-color="#FFFFFF" stop-opacity="0"/>
      <stop offset="0.84" stop-color="#000000" stop-opacity="0"/>
      <stop offset="1" stop-color="#2A0003" stop-opacity="0.3"/>
    </linearGradient>
    ${holeMask(t, "holes")}
    <clipPath id="bodyClip"><path d="${t.body}"/></clipPath>
    <filter id="drop" x="-20%" y="-20%" width="140%" height="140%">
      <feDropShadow dx="0" dy="12" stdDeviation="14" flood-color="#000" flood-opacity="0.3"/>
    </filter>
    <filter id="lift" x="-40%" y="-30%" width="180%" height="170%"><feGaussianBlur stdDeviation="${small ? 10 : 16}"/></filter>
    <clipPath id="plateClip"><path d="${plate}"/></clipPath>
  </defs>
  <g filter="url(#drop)"><path d="${plate}" fill="url(#plate)"/></g>
  <g clip-path="url(#plateClip)">
    <rect x="100" y="100" width="824" height="824" fill="url(#glow)"/>
    <g transform="translate(0 ${small ? 14 : 22})" opacity="0.6" filter="url(#lift)"><path d="${t.plug}"/><path d="${t.body}"/></g>
    <path d="${t.plug}" fill="url(#plug)" mask="url(#holes)"/>
    <path d="${t.body}" fill="url(#body)"/>
    <g clip-path="url(#bodyClip)">${bandMarkup(t, small)}</g>
    ${small ? "" : `<path d="${t.body}" fill="url(#sheen)"/>`}
    <path d="${plate}" fill="none" stroke="url(#rim)" stroke-width="6"/>
  </g>
</svg>
`;
}

/** Flat tile for favicons: no filters, crisp at small sizes. */
function tileSvg(small = true) {
  const t = token(small);
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="100 100 824 824"><defs><clipPath id="b"><path d="${t.body}"/></clipPath>${holeMask(t, "h")}</defs>` +
    `<path d="${squircle()}" fill="${C.charcoal}"/><path d="${t.plug}" fill="${C.gold}" mask="url(#h)"/><path d="${t.body}" fill="${C.red}"/><g clip-path="url(#b)">${bandMarkup(t, small)}</g></svg>\n`;
}

/** The token glyph alone, cropped to its bounds. */
function glyphSvg(small = false) {
  const t = token(small);
  const { bx, py, bw, by, bh } = t.box;
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="${r(bx)} ${r(py)} ${r(bw)} ${r(by + bh - py)}"><defs><clipPath id="b"><path d="${t.body}"/></clipPath>${holeMask(t, "h")}</defs>` +
    `<path d="${t.plug}" fill="${C.gold}" mask="url(#h)"/><path d="${t.body}" fill="${C.red}"/><g clip-path="url(#b)">${bandMarkup(t, small)}</g></svg>\n`;
}

/** The stitched divider: one repeat of a romb and a cross between dotted borders, tiled horizontally. */
function stitchTile() {
  const motif = altita(["romb", "cross"], 2).map((row) => row + "..".slice(0, 2));
  const cell = 6;
  const s = stitches(motif, 0, 0, cell);
  const w = motif[0].length * cell, h = motif.length * cell;
  const st = (d, c) => (d ? `<path d="${d}" fill="none" stroke="${c}" stroke-width="1.7" stroke-linecap="round"/>` : "");
  return `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}">${st(s.G, C.gold)}${st(s.R, C.red)}</svg>\n`;
}

const full = token(false), small = token(true);
mkdirSync("../docs/assets", { recursive: true });
writeFileSync("../docs/assets/icon.svg", iconSvg(false));
writeFileSync("../docs/assets/icon-small.svg", iconSvg(true));
mkdirSync("public/brand", { recursive: true });
writeFileSync("public/brand/mark.svg", glyphSvg(false));
writeFileSync("public/brand/mark-tile.svg", tileSvg(false));
writeFileSync("public/brand/stitch.svg", stitchTile());
writeFileSync("public/favicon.svg", tileSvg(true));
mkdirSync("src/components/brand", { recursive: true });
const g = (t, isSmall) => ({
  body: t.body,
  plug: t.plug,
  holes: t.holes,
  band: isSmall ? { gold: t.band.gold, linen: t.band.linen } : { G: t.band.G, L: t.band.L, R: t.band.R, stitch: t.band.stitch, stripe: t.band.stripe },
  glyph: [r(t.box.bx), r(t.box.py), r(t.box.bw), r(t.box.by + t.box.bh - t.box.py)],
});
writeFileSync(
  "src/components/brand/geometry.ts",
  `/* Generated by scripts/gen-brand.mjs. Do not edit by hand. 1024 px icon grid; the plate spans 100 to 924. */\n` +
    `export const MARK = ${JSON.stringify({ plate: squircle(), ...g(full, false), small: g(small, true) }, null, 2)} as const;\n\n` +
    `/** Cross-stitch grids (R red, G gold, L linen, . bare). See docs/brand.md. */\n` +
    `export const MOTIFS = ${JSON.stringify(MOTIFS, null, 2)} as const;\n\n` +
    `export const ALTITA = ${JSON.stringify(ALTITA, null, 2)} as const;\n`,
);
console.log("brand written");
