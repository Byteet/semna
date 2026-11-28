/**
 * Screenshots pages at phone and desktop widths, full page, and reports console errors and
 * horizontal overflow. Usage: node scripts/shoot.mjs [baseUrl] [paths...]
 * Output: .scratch/shots/<name>-<width>.png (gitignored).
 */
import { chromium } from "playwright";
import { mkdirSync } from "node:fs";

const base = process.argv[2] || "http://127.0.0.1:4321";
const paths = process.argv.slice(3).length ? process.argv.slice(3) : ["/", "/ru", "/en"];
const widths = (process.env.WIDTHS || "390,1440").split(",").map(Number);
const scheme = process.env.SCHEME || "light";
mkdirSync(".scratch/shots", { recursive: true });

const browser = await chromium.launch();
for (const w of widths) {
  const ctx = await browser.newContext({ viewport: { width: w, height: w < 800 ? 844 : 900 }, deviceScaleFactor: 1, colorScheme: scheme, reducedMotion: "reduce" });
  for (const p of paths) {
    const page = await ctx.newPage();
    const errors = [];
    page.on("console", (m) => m.type() === "error" && errors.push(m.text()));
    page.on("pageerror", (e) => errors.push(String(e)));
    await page.goto(base + p, { waitUntil: "networkidle" });
    await page.evaluate(async () => {
      for (let y = 0; y < document.body.scrollHeight; y += 600) { window.scrollTo(0, y); await new Promise((r) => setTimeout(r, 60)); }
      window.scrollTo(0, 0);
      document.querySelectorAll('img[loading="lazy"]').forEach((i) => (i.loading = "eager"));
      await document.fonts.ready;
    });
    await page.waitForLoadState("networkidle");
    await page.waitForTimeout(300);
    const overflow = await page.evaluate(() => document.documentElement.scrollWidth - window.innerWidth);
    const name = (p === "/" ? "ro-home" : p.replace(/^\//, "").replace(/\//g, "_")) + `-${w}${scheme === "dark" ? "-dark" : ""}`;
    await page.screenshot({ path: `.scratch/shots/${name}.png`, fullPage: true });
    console.log(`${name}: overflow=${overflow}px errors=${errors.length}${errors.length ? " " + errors.slice(0, 3).join(" | ") : ""}`);
    await page.close();
  }
  await ctx.close();
}
await browser.close();
