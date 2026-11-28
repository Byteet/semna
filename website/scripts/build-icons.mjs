/**
 * Raster icons from the app icon and the generated mark.
 *   node scripts/build-icons.mjs <path to AppIcon.icns converted PNG (1024)>
 * Writes public/favicon.ico (16+32+48, PNG payloads), public/apple-touch-icon.png,
 * public/icon-512.png and public/brand/app-icon-256.png / 512.
 */
import sharp from "sharp";
import { readFileSync, writeFileSync } from "node:fs";

const src = process.argv[2];
if (!src) throw new Error("pass the 1024 px app icon PNG");

const sizes = [16, 32, 48];
// The macOS icon carries transparent padding; crop to the squircle for tiny sizes.
const crop = sharp(src).extract({ left: 100, top: 100, width: 824, height: 824 });
const cropped = await crop.png().toBuffer();
const pngs = await Promise.all(sizes.map((s) => sharp(cropped).resize(s, s).png().toBuffer()));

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

const tile = readFileSync("public/brand/mark-tile.svg");
await sharp(tile, { density: 400 }).resize(180, 180).png().toFile("public/apple-touch-icon.png");
await sharp(tile, { density: 600 }).resize(512, 512).png().toFile("public/icon-512.png");
await sharp(src).resize(256, 256).png({ compressionLevel: 9 }).toFile("public/brand/app-icon-256.png");
await sharp(src).resize(512, 512).png({ compressionLevel: 9 }).toFile("public/brand/app-icon-512.png");
await sharp(src).resize(256, 256).webp({ quality: 90 }).toFile("public/brand/app-icon-256.webp");
console.log("icons written");
