/**
 * Cuts the app's real screenshots (made by the app's own capture, fictional test certificate "Ștefan Țurcanu,
 * Întreprinderea Test") into the sizes the pages use: public/img/app/<state>-<lang>-<scheme>-<width>.{avif,webp}.
 *   node scripts/cut-app-shots.mjs <folder with ro-light-03-sign-pdf.png …>
 * Only the states in scripts/app-captures.mjs are published, and captures listed there as BROKEN are skipped (and
 * removed if an earlier run published them), so AppShot falls back to the light capture for them.
 */
import sharp from "sharp";
import { existsSync, mkdirSync, rmSync, writeFileSync } from "node:fs";
import path from "node:path";
import { BROKEN, STATES, WINDOWS } from "./app-captures.mjs";

const src = process.argv[2];
if (!src) throw new Error("pass the screenshot folder");
const out = "public/img/app";
mkdirSync(out, { recursive: true });
for (const lang of ["ro", "en"]) {
  for (const scheme of ["light", "dark"]) {
    for (const state of STATES) {
      const widths = [960, 1600];
      if (BROKEN.includes(`${lang}-${scheme}-${state}`)) {
        for (const w of widths) for (const ext of ["webp", "avif"]) rmSync(`${out}/${state}-${lang}-${scheme}-${w}.${ext}`, { force: true });
        continue;
      }
      const file = path.join(src, `${lang}-${scheme}-${state}.png`);
      if (!existsSync(file)) { console.log("missing", file); continue; }
      for (const w of widths) {
        const base = sharp(file).resize({ width: w });
        await base.clone().webp({ quality: 82, alphaQuality: 90 }).toFile(`${out}/${state}-${lang}-${scheme}-${w}.webp`);
        await base.clone().avif({ quality: 58, effort: 6 }).toFile(`${out}/${state}-${lang}-${scheme}-${w}.avif`);
      }
    }
  }
}
// Separate windows: full and half width, and their sizes for the page.
const windows = {};
for (const state of WINDOWS) {
  for (const lang of ["ro", "en"]) {
    for (const scheme of ["light", "dark"]) {
      const file = path.join(src, `${lang}-${scheme}-${state}.png`);
      if (BROKEN.includes(`${lang}-${scheme}-${state}`) || !existsSync(file)) continue;
      const { width, height } = await sharp(file).metadata();
      (windows[state] ??= {})[`${lang}-${scheme}`] = [width, height];
      for (const [size, w] of [["sm", Math.round(width / 2)], ["lg", width]]) {
        const base = sharp(file).resize({ width: w });
        await base.clone().webp({ quality: 84, alphaQuality: 90 }).toFile(`${out}/${state}-${lang}-${scheme}-${size}.webp`);
        await base.clone().avif({ quality: 60, effort: 6 }).toFile(`${out}/${state}-${lang}-${scheme}-${size}.avif`);
      }
    }
  }
}
writeFileSync("src/data/app-windows.json", JSON.stringify(windows, null, 2) + "\n");
console.log("app shots written");
