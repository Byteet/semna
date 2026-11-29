/**
 * Cuts close-ups of the real app (the token card and its PIN and PUK actions) from the same full captures as scripts/cut-app-shots.mjs:
 *   node scripts/cut-app-crops.mjs <folder with ro-light-03-sign-pdf.png …>
 * Writes public/img/app/crop-<name>-<lang>-<scheme>-<width>.{avif,webp} at half and full capture resolution, and
 * src/data/app-crops.json with each crop's size and the app surface colour at its corner, so the page can sit the
 * close-up on the same colour. Boxes are in capture pixels (2360 x 1560, the window at 2x). The app lays out the
 * same in every language and appearance, so one box serves all four captures of a state.
 */
import sharp from "sharp";
import { existsSync, mkdirSync, writeFileSync } from "node:fs";
import path from "node:path";
import { BROKEN } from "./app-captures.mjs";

const src = process.argv[2];
if (!src) throw new Error("pass the screenshot folder");

export const CROPS = {
  token: { state: "14-token-panel", box: [1445, 236, 868, 903] },
};

const out = "public/img/app";
mkdirSync(out, { recursive: true });
const manifest = {};
const hex = (b) => "#" + [...b.slice(0, 3)].map((n) => n.toString(16).padStart(2, "0")).join("");

for (const [name, { state, box }] of Object.entries(CROPS)) {
  const [left, top, width, height] = box;
  const entry = { w: width, h: height, widths: [Math.round(width / 2), width], bg: {} };
  for (const lang of ["ro", "en"]) {
    for (const scheme of ["light", "dark"]) {
      const key = `${lang}-${scheme}`;
      const file = path.join(src, `${key}-${state}.png`);
      if (BROKEN.includes(`${key}-${state}`) || !existsSync(file)) continue;
      const crop = sharp(file).extract({ left, top, width, height });
      const corner = await crop.clone().extract({ left: 2, top: 2, width: 1, height: 1 }).raw().toBuffer();
      entry.bg[key] = hex(corner);
      for (const w of entry.widths) {
        const base = crop.clone().resize({ width: w });
        await base.clone().webp({ quality: 84 }).toFile(`${out}/crop-${name}-${lang}-${scheme}-${w}.webp`);
        await base.clone().avif({ quality: 60, effort: 6 }).toFile(`${out}/crop-${name}-${lang}-${scheme}-${w}.avif`);
      }
    }
  }
  manifest[name] = entry;
}
mkdirSync("src/data", { recursive: true });
writeFileSync("src/data/app-crops.json", JSON.stringify(manifest, null, 2) + "\n");
console.log("app crops written");
