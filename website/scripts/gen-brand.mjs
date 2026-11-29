/**
 * The Semna mark: a crimson thread that starts at a stitched rhombus, runs as a handwritten signature (a tall
 * loop, then a small loop) and passes through the eye of a gold needle. Linen plate. Palette "Ie" (docs/brand.md).
 *
 * The geometry is plain numbers in a 1024 px grid (y down), mirrored exactly in Sources/SemnaCore/BrandMark.swift,
 * which renders the app icon (scripts/make-icon.swift) and the in-app mark. Outputs:
 *
 *   ../docs/assets/icon.svg            full app icon (1024, macOS grid, depth, fine weave)
 *   ../docs/assets/icon-small.svg      simplified icon for 16 and 32 px (thicker thread, one loop, solid rhombus)
 *   src/components/brand/geometry.ts   paths for the React mark, the stitch motifs and the altiță
 *   public/brand/mark.svg              thread and needle alone (for light grounds)
 *   public/brand/mark-tile.svg         flat tile (linen squircle + mark)
 *   public/brand/stitch.svg            the stitched band as a repeating tile for dividers
 *   public/favicon.svg                 flat tile, small geometry
 *
 * Run: node scripts/gen-brand.mjs, then node scripts/build-icons.mjs for the web rasters.
 */
import { mkdirSync, writeFileSync } from "node:fs";

export const C = {
  linen: "#F3EEE4",
  plateTop: "#F8F3EA",
  plateBottom: "#E6DDCC",
  red: "#A3262A",
  redHi: "#C9474D",
  gold: "#C99A2E",
  goldHi: "#EBCB72",
  goldLo: "#A97D1C",
  charcoal: "#1D1B1B",
};

const r = (n) => Math.round(n * 10) / 10;

/** Apple style continuous corner plate: a superellipse, n = 5, centred in the 1024 grid. */
function squircle(cx = 512, cy = 512, a = 412, n = 5, steps = 240) {
  const pts = [];
  for (let i = 0; i < steps; i++) {
    const t = (i / steps) * 2 * Math.PI, c = Math.cos(t), s = Math.sin(t);
    pts.push(`${r(cx + a * Math.sign(c) * Math.abs(c) ** (2 / n))} ${r(cy + a * Math.sign(s) * Math.abs(s) ** (2 / n))}`);
  }
  return `M${pts.join("L")}Z`;
}

// ---------------------------------------------------------------------------------------------------------
// The mark. Keep these numbers identical to BrandMark.swift.
// ---------------------------------------------------------------------------------------------------------

/** Thread centre lines (absolute M and C only), stroke widths, start knot and needle, per variant. */
export const SPEC = {
  full: {
    thread:
      "M262 642C330 642 420 590 470 500C505 435 530 370 512 342C494 316 458 334 444 382" +
      "C420 462 370 590 362 670C356 730 400 754 460 738C520 722 580 680 620 642" +
      "C650 614 676 586 688 558C700 526 662 512 640 538C618 564 628 616 680 620" +
      "C750 624 830 570 858 470C876 410 882 330 873 262C870 238 866 222 860 206",
    width: 20,
    knot: { cx: 214, cy: 642, cell: 19 },
    needle: { ex: 902, ey: 228, px: 668, py: 462, half: 17, eyeAt: 44, eyeLen: 64, eyeHalf: 9.5 },
  },
  small: {
    thread: "M262 672C350 670 440 614 486 524C520 454 542 374 512 342C482 312 446 354 440 428C430 548 446 674 530 688C630 706 770 624 820 454C842 384 846 324 838 262C836 248 833 238 830 230",
    width: 60,
    knot: { cx: 214, cy: 672, cell: 30 },
    needle: { ex: 886, ey: 200, px: 660, py: 426, half: 32, eyeAt: 66, eyeLen: 74, eyeHalf: 13 },
  },
};

/** The start knot on the motif grid: red around a gold heart (MOTIFS.knot). */
const KNOT = ["..R..", ".RGR.", "RGGGR", ".RGR.", "..R.."];

const K = 0.5523; // cubic quarter circle

/** Needle body and eye: straight shoulder, tapered point, round eye end; the eye is a capsule slot. */
function needlePaths({ ex, ey, px, py, half: h, eyeAt, eyeLen, eyeHalf: eh }) {
  const L = Math.hypot(px - ex, py - ey);
  const d = [(px - ex) / L, (py - ey) / L], n = [-d[1], d[0]];
  const at = (t, o) => [ex + d[0] * t + n[0] * o, ey + d[1] * t + n[1] * o];
  const P = (p) => `${r(p[0])} ${r(p[1])}`;
  const sh = L * 0.22;
  const a = at(0, h), b = at(sh, h), tip = at(L, 0), e = at(sh, -h), f = at(0, -h), back = at(-h, 0);
  const body =
    `M${P(a)}L${P(b)}Q${P(at(L * 0.62, h * 0.55))} ${P(tip)}Q${P(at(L * 0.62, -h * 0.55))} ${P(e)}L${P(f)}` +
    `C${P(at(-K * h, -h))} ${P(at(-h, -K * h))} ${P(back)}C${P(at(-h, K * h))} ${P(at(-K * h, h))} ${P(a)}Z`;
  const t0 = eyeAt - eyeLen / 2 + eh, t1 = eyeAt + eyeLen / 2 - eh;
  const eye =
    `M${P(at(t0, eh))}L${P(at(t1, eh))}C${P(at(t1 + K * eh, eh))} ${P(at(t1 + eh, K * eh))} ${P(at(t1 + eh, 0))}` +
    `C${P(at(t1 + eh, -K * eh))} ${P(at(t1 + K * eh, -eh))} ${P(at(t1, -eh))}L${P(at(t0, -eh))}` +
    `C${P(at(t0 - K * eh, -eh))} ${P(at(t0 - eh, -K * eh))} ${P(at(t0 - eh, 0))}C${P(at(t0 - eh, K * eh))} ${P(at(t0 - K * eh, eh))} ${P(at(t0, eh))}Z`;
  return { body, eye };
}

/** Full: X stitches per cell. Small: a solid rhombus with a gold heart. */
function knotPaths({ cx, cy, cell: s }, detail) {
  if (!detail) {
    const dia = (q) => `M${r(cx)} ${r(cy - q)}L${r(cx + q)} ${r(cy)}L${r(cx)} ${r(cy + q)}L${r(cx - q)} ${r(cy)}Z`;
    return { red: dia(s * 2.6), gold: dia(s * 1.1) };
  }
  const out = { R: "", G: "" }, pad = s * 0.14;
  KNOT.forEach((row, j) =>
    [...row].forEach((ch, i) => {
      if (ch === ".") return;
      const x = cx + (i - 2.5) * s, y = cy + (j - 2.5) * s;
      out[ch] += `M${r(x + pad)} ${r(y + pad)}L${r(x + s - pad)} ${r(y + s - pad)}M${r(x + s - pad)} ${r(y + pad)}L${r(x + pad)} ${r(y + s - pad)}`;
    }),
  );
  return { redStitches: out.R, goldStitches: out.G, stitch: r(s * 0.36) };
}

/**
 * The mark's place on the plate, mirrored from BrandMark.plateFit: the ink is scaled into a box centred on the
 * plate (600 units wide for full, 650 for small), so it keeps a clear margin from the rounded corners.
 */
export const PLATE_FIT = { full: "translate(79.25 133.73) scale(0.7973)", small: "translate(73.95 130.48) scale(0.8312)" };

function variant(name) {
  const v = SPEC[name], detail = name === "full";
  return { thread: v.thread, width: v.width, ...needlePaths(v.needle), knot: knotPaths(v.knot, detail), detail };
}

function markMarkup(m, { highlight = m.detail, ids = "" } = {}) {
  const knot = m.detail
    ? `<g fill="none" stroke-linecap="round" stroke-width="${m.knot.stitch}"><path d="${m.knot.redStitches}" stroke="${C.red}"/><path d="${m.knot.goldStitches}" stroke="${C.gold}"/></g>`
    : `<path d="${m.knot.red}" fill="${C.red}"/><path d="${m.knot.gold}" fill="${C.gold}"/>`;
  return (
    `<path d="${m.thread}" fill="none" stroke="${C.red}" stroke-width="${m.width}" stroke-linecap="round" stroke-linejoin="round"/>` +
    (highlight ? `<path d="${m.thread}" fill="none" stroke="${C.redHi}" stroke-opacity=".5" stroke-width="${r(m.width * 0.3)}" stroke-linecap="round" transform="translate(-2 -3)"/>` : "") +
    `<path d="${m.body} ${m.eye}" fill="url(#gold${ids})" fill-rule="evenodd"/>` +
    knot
  );
}

const goldGradient = (id) =>
  `<linearGradient id="${id}" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="${C.goldHi}"/><stop offset="1" stop-color="${C.goldLo}"/></linearGradient>`;

function iconSvg(name) {
  const m = variant(name), plate = squircle(), small = name === "small";
  return `<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">
  <title>Semna</title>
  <defs>
    <linearGradient id="plate" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${C.plateTop}"/><stop offset="1" stop-color="${C.plateBottom}"/></linearGradient>
    ${goldGradient("gold")}
    <pattern id="weave" width="8" height="8" patternUnits="userSpaceOnUse"><path d="M0 2H8M0 6H8" stroke="#8C7A5E" stroke-opacity=".07" stroke-width="1.6"/><path d="M2 0V8M6 0V8" stroke="#FFFFFF" stroke-opacity=".22" stroke-width="1.2"/></pattern>
    <filter id="drop" x="-20%" y="-20%" width="140%" height="140%"><feDropShadow dx="0" dy="12" stdDeviation="14" flood-color="#000" flood-opacity=".22"/></filter>
    <filter id="lift" x="-20%" y="-20%" width="140%" height="140%"><feDropShadow dx="0" dy="${small ? 5 : 6}" stdDeviation="${small ? 4 : 5}" flood-color="#3A1A0A" flood-opacity=".26"/></filter>
    <clipPath id="pc"><path d="${plate}"/></clipPath>
  </defs>
  <g filter="url(#drop)"><path d="${plate}" fill="url(#plate)"/></g>
  <g clip-path="url(#pc)">
    ${small ? "" : `<rect x="100" y="100" width="824" height="824" fill="url(#weave)"/>`}
    <g filter="url(#lift)"><g transform="${PLATE_FIT[name]}">${markMarkup(m)}</g></g>
    <path d="${plate}" fill="none" stroke="#FFFFFF" stroke-opacity=".6" stroke-width="4"/>
  </g>
</svg>
`;
}

/** Flat tile for favicons: no filters; a hairline keeps the linen plate visible on light tabs. */
function tileSvg(name) {
  const m = variant(name);
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="100 100 824 824"><defs>${goldGradient("gold")}</defs>` +
    `<path d="${squircle()}" fill="#FAF7F1" stroke="${C.charcoal}" stroke-opacity="${m.detail ? ".14" : ".2"}" stroke-width="${m.detail ? 12 : 30}"/><g transform="${PLATE_FIT[name]}">${markMarkup(m, { highlight: false })}</g></svg>\n`;
}

/** Thread and needle alone, cropped to the drawing. */
const GLYPH_BOX = { full: [150, 160, 790, 640], small: [120, 160, 800, 620] };
function glyphSvg(name) {
  const m = variant(name);
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="${GLYPH_BOX[name].join(" ")}"><defs>${goldGradient("gold")}</defs>${markMarkup(m, { highlight: false })}</svg>\n`;
}

// ---------------------------------------------------------------------------------------------------------
// Cross-stitch: the shared motifs (docs/brand.md). R red, G gold, L linen, . bare cloth.
// ---------------------------------------------------------------------------------------------------------
export const MOTIFS = {
  romb: ["...G...", "..G.G..", ".G.R.G.", "G.RRR.G", ".G.R.G.", "..G.G..", "...G..."],
  star: ["R...R...R", ".R..R..R.", "..R.R.R..", "...RRR...", "RRRRGRRRR", "...RRR...", "..R.R.R..", ".R..R..R.", "R...R...R"],
  cross: [".G.", "GGG", ".G."],
  knot: KNOT,
};

/** An altiță: motifs side by side on a common centre line, a dotted gold border above and below. */
function altita(sequence, gap = 2) {
  const h = Math.max(...sequence.map((m) => MOTIFS[m].length));
  const cols = [];
  sequence.forEach((m, k) => {
    const g = MOTIFS[m], off = (h - g.length) / 2;
    for (let i = 0; i < g[0].length; i++) cols.push(Array.from({ length: h }, (_, j) => (j >= off && j < off + g.length ? g[j - off][i] : ".")));
    if (k < sequence.length - 1) for (let q = 0; q < gap; q++) cols.push(Array(h).fill("."));
  });
  const w = cols.length;
  const rows = Array.from({ length: h }, (_, j) => cols.map((c) => c[j]).join(""));
  const border = Array.from({ length: w }, (_, i) => (i % 2 ? "." : "G")).join("");
  const bare = ".".repeat(w);
  return [border, bare, ...rows, bare, border];
}
export const ALTITA = altita(["romb", "cross", "star", "cross", "romb", "cross", "star", "cross", "romb", "cross", "star", "cross", "romb"]);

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

/** The stitched divider: one repeat of a romb and a cross between dotted borders, tiled horizontally. */
function stitchTile() {
  const motif = altita(["romb", "cross"], 2).map((row) => row + "..");
  const cell = 6;
  const s = stitches(motif, 0, 0, cell);
  const w = motif[0].length * cell, h = motif.length * cell;
  const st = (d, c) => (d ? `<path d="${d}" fill="none" stroke="${c}" stroke-width="1.7" stroke-linecap="round"/>` : "");
  return `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}">${st(s.G, C.gold)}${st(s.R, C.red)}</svg>\n`;
}

// ---------------------------------------------------------------------------------------------------------
mkdirSync("../docs/assets", { recursive: true });
writeFileSync("../docs/assets/icon.svg", iconSvg("full"));
writeFileSync("../docs/assets/icon-small.svg", iconSvg("small"));
mkdirSync("public/brand", { recursive: true });
writeFileSync("public/brand/mark.svg", glyphSvg("full"));
writeFileSync("public/brand/mark-tile.svg", tileSvg("full"));
writeFileSync("public/brand/stitch.svg", stitchTile());
writeFileSync("public/favicon.svg", tileSvg("small"));
mkdirSync("src/components/brand", { recursive: true });
const pick = (name) => {
  const m = variant(name);
  return { thread: m.thread, width: m.width, needle: m.body, eye: m.eye, knot: m.knot, glyph: GLYPH_BOX[name], fit: PLATE_FIT[name] };
};
writeFileSync(
  "src/components/brand/geometry.ts",
  `/* Generated by scripts/gen-brand.mjs. Do not edit by hand. 1024 px grid, y down; the plate spans 100 to 924. */\n` +
    `export const MARK = ${JSON.stringify({ plate: squircle(), full: pick("full"), small: pick("small") }, null, 2)} as const;\n\n` +
    `/** Cross-stitch grids (R red, G gold, L linen, . bare). See docs/brand.md. */\n` +
    `export const MOTIFS = ${JSON.stringify(MOTIFS, null, 2)} as const;\n\n` +
    `export const ALTITA = ${JSON.stringify(ALTITA, null, 2)} as const;\n`,
);
console.log("brand written");
