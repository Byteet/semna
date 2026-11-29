/**
 * Cuts the app's real screenshots (made by the app's own capture, fictional test certificate "Ștefan Țurcanu,
 * Întreprinderea Test") into the sizes the guides use: public/img/app/<state>-<lang>-<scheme>-<width>.{avif,webp}.
 *   node scripts/cut-app-shots.mjs <folder with ro-light-03-sign-pdf.png …>
 * Only the states listed below are published. 06-sign-signed is left out on purpose: its Saved panel shows a
 * local folder path.
 */
import sharp from "sharp";
import { existsSync, mkdirSync } from "node:fs";
import path from "node:path";

const src = process.argv[2];
if (!src) throw new Error("pass the screenshot folder");
export const STATES = ["02-sign-notoken", "03-sign-pdf", "04-sign-queued", "05-sign-progress", "07-verify-valid", "10-history", "11-websites", "12-encrypt", "14-token-panel"];
const out = "public/img/app";
mkdirSync(out, { recursive: true });
for (const lang of ["ro", "en"]) {
  for (const scheme of ["light", "dark"]) {
    for (const state of STATES) {
      const file = path.join(src, `${lang}-${scheme}-${state}.png`);
      if (!existsSync(file)) { console.log("missing", file); continue; }
      for (const w of [960, 1600]) {
        const base = sharp(file).resize({ width: w });
        await base.clone().webp({ quality: 82, alphaQuality: 90 }).toFile(`${out}/${state}-${lang}-${scheme}-${w}.webp`);
        await base.clone().avif({ quality: 58, effort: 6 }).toFile(`${out}/${state}-${lang}-${scheme}-${w}.avif`);
      }
    }
  }
}
console.log("app shots written");
