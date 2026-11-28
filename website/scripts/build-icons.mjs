/**
 * Web and README rasters from the SVG sources written by scripts/gen-brand.mjs. The macOS .icns is rendered by
 * scripts/make-icon.swift from Sources/SemnaCore/BrandMark.swift (the same geometry), so the app icon and the
 * in-app mark come from one Swift source.
 *   node scripts/gen-brand.mjs && node scripts/build-icons.mjs
 * Writes:
 *   ../docs/assets/icon.png                    256 px, README header
 *   public/favicon.ico                         16 + 32 + 48 (PNG payloads)
 *   public/apple-touch-icon.png                180 px, full bleed square (iOS rounds it)
 *   public/icon-512.png                        512 px, full bleed square
 *   public/brand/app-icon-256.png|webp, app-icon-512.png
 */
import sharp from "sharp";
import { readFileSync, writeFileSync } from "node:fs";

const full = readFileSync("../docs/assets/icon.svg");
const favicon = readFileSync("public/favicon.svg");

// The sources are 1024 px; downsampling from that keeps small sizes crisp.
const render = (svg, px) => sharp(svg, { density: 72 }).resize(px, px, { kernel: "lanczos3" }).png({ compressionLevel: 9 }).toBuffer();

// ---------- README and site copies of the app icon ----------
writeFileSync("../docs/assets/icon.png", await render(full, 256));
writeFileSync("public/brand/app-icon-512.png", await render(full, 512));
writeFileSync("public/brand/app-icon-256.png", await render(full, 256));
await sharp(await render(full, 256)).webp({ quality: 90 }).toFile("public/brand/app-icon-256.webp");

// ---------- favicon.ico: the flat tile ----------
const sizes = [16, 32, 48];
const pngs = await Promise.all(sizes.map((s) => sharp(favicon, { density: 300 }).resize(s, s).png().toBuffer()));
const header = Buffer.alloc(6);
header.writeUInt16LE(0, 0); header.writeUInt16LE(1, 2); header.writeUInt16LE(sizes.length, 4);
let offset = 6 + 16 * sizes.length;
const entries = pngs.map((png, i) => {
  const e = Buffer.alloc(16);
  e.writeUInt8(sizes[i] % 256, 0); e.writeUInt8(sizes[i] % 256, 1);
  e.writeUInt16LE(1, 4); e.writeUInt16LE(32, 6);
  e.writeUInt32LE(png.length, 8); e.writeUInt32LE(offset, 12);
  offset += png.length;
  return e;
});
writeFileSync("public/favicon.ico", Buffer.concat([header, ...entries, ...pngs]));

// ---------- Touch icons: full bleed charcoal square, the platform rounds the corners ----------
const glyph = readFileSync("public/brand/mark.svg");
async function touch(px) {
  const h = Math.round(px * 0.62);
  const g = await sharp(glyph, { density: 600 }).resize({ height: h }).png().toBuffer();
  const { width } = await sharp(g).metadata();
  const bg = Buffer.from(
    `<svg xmlns="http://www.w3.org/2000/svg" width="${px}" height="${px}"><defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#353030"/><stop offset="1" stop-color="#121010"/></linearGradient></defs><rect width="${px}" height="${px}" fill="url(#g)"/></svg>`,
  );
  return sharp(bg).composite([{ input: g, left: Math.round((px - width) / 2), top: Math.round((px - h) / 2) }]).png({ compressionLevel: 9 }).toBuffer();
}
writeFileSync("public/apple-touch-icon.png", await touch(180));
writeFileSync("public/icon-512.png", await touch(512));
console.log("icons written");
