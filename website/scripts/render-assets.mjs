/**
 * Renders the brand images from the site's own HTML/CSS app illustrations, so the README, the social card
 * and the site look like one brand. Needs the built site running (npm run build && npm start).
 *
 *   node scripts/render-assets.mjs [baseUrl]
 *
 * Writes:
 *   public/og/og-{ro,ru,en}.png                    1200x630 Open Graph cards
 *   ../docs/assets/readme-hero.png                 1920x1080 README hero
 *   ../docs/assets/features/<id>.png               1200x900 one per feature
 *   ../docs/assets/social-preview.png              1280x640 GitHub social card
 */
import { chromium } from "playwright";
import sharp from "sharp";
import { mkdirSync, statSync, writeFileSync } from "node:fs";

const base = process.argv[2] || "http://127.0.0.1:4321";
const FEATURES = ["sign-pdf", "sign-files", "verify", "websites", "token", "batch", "protect", "history"];
mkdirSync("public/og", { recursive: true });
mkdirSync("../docs/assets/features", { recursive: true });

const browser = await chromium.launch();
const ctx = await browser.newContext({ viewport: { width: 1920, height: 1200 }, deviceScaleFactor: 2, colorScheme: "light", reducedMotion: "reduce" });

/** Builds a stage over the page and returns its locator. `html` gets the cloned window via a placeholder. */
async function stage(page, { w, h, html, cloneSelector, cloneWidth }) {
  await page.evaluate(({ w, h, html, cloneSelector, cloneWidth }) => {
    document.getElementById("__stage")?.remove();
    const s = document.createElement("div");
    s.id = "__stage";
    s.style.cssText = `position:fixed;left:0;top:0;width:${w}px;height:${h}px;z-index:99999;overflow:hidden;`;
    s.innerHTML = html;
    document.body.appendChild(s);
    if (cloneSelector) {
      const src = document.querySelector(cloneSelector);
      const clone = src.cloneNode(true);
      clone.style.width = cloneWidth + "px";
      s.querySelector("[data-slot]").appendChild(clone);
    }
    window.scrollTo(0, 0);
  }, { w, h, html, cloneSelector, cloneWidth });
  await page.evaluate(() => document.fonts.ready);
  await page.waitForTimeout(150);
  return page.locator("#__stage");
}

async function save(locator, out, w, h, { photo = false } = {}) {
  const buf = await locator.screenshot({ type: "png" });
  const img = sharp(buf).resize(w, h);
  if (photo) {
    // A photograph needs more than 256 colours: truecolour, stepping the size down to stay near 400 KB.
    let png = await img.clone().png({ compressionLevel: 9, effort: 10, adaptiveFiltering: true }).toBuffer();
    for (const scale of [0.92, 0.86]) {
      if (png.length <= 410_000) break;
      png = await sharp(buf).resize(Math.round(w * scale), Math.round(h * scale)).png({ compressionLevel: 9, effort: 10, adaptiveFiltering: true }).toBuffer();
    }
    writeFileSync(out, png);
    console.log(out, Math.round(statSync(out).size / 1024) + " KB");
    return;
  }
  let png = await img.clone().png({ palette: true, quality: 92, effort: 10, dither: 0.6 }).toBuffer();
  for (const colours of [128, 96, 64]) {
    if (png.length <= 390_000) break;
    png = await img.clone().png({ palette: true, colours, quality: 85, effort: 10, dither: 0.8 }).toBuffer();
  }
  writeFileSync(out, png);
  console.log(out, Math.round(statSync(out).size / 1024) + " KB");
}

const SLAB = (left) => `<div style="position:absolute;top:0;bottom:0;left:${left};right:0;background:linear-gradient(150deg,#343A9A,#1A1B4E)"></div>`;
const SEAL = (style) => `<svg viewBox="0 0 100 100" style="position:absolute;${style}"><use href="#__seal"/></svg>`;

async function sealDefs(page) {
  // The ring path from the page's own brand mark.
  return page.evaluate(() => document.querySelector(".brand-mark path")?.getAttribute("d") || "");
}

// ---------- README and social: English ----------
{
  const page = await ctx.newPage();
  await page.goto(base + "/en", { waitUntil: "networkidle" });
  const ring = await sealDefs(page);
  const defs = `<svg width="0" height="0" style="position:absolute"><defs><path id="__seal" d="${ring}" fill="#F8F5EF"/></defs></svg>`;

  // Features: canvas, indigo slab on the right, window centred.
  for (const id of FEATURES) {
    const loc = await stage(page, {
      w: 1200, h: 900, cloneSelector: `[data-shot="${id}"]`, cloneWidth: 1040,
      html: `${defs}<div style="position:absolute;inset:0;background:#F3F2EE"></div>${SLAB("58%")}${SEAL("width:620px;right:-170px;top:-160px;opacity:.07")}
        <div data-slot style="position:absolute;left:80px;top:50%;transform:translateY(-50%)"></div>`,
    });
    await save(loc, `../docs/assets/features/${id}.png`, 1200, 900);
  }

  // README hero: the signing window on cream paper with the wax seal and pen.
  {
    const loc = await stage(page, {
      w: 1920, h: 1080, cloneSelector: `[data-shot="hero"]`, cloneWidth: 1180,
      html: `<img src="/img/paper-2000.webp" style="position:absolute;inset:0;width:100%;height:100%;object-fit:cover;object-position:70% 50%">
        <div data-slot style="position:absolute;left:150px;top:50%;transform:translateY(-50%)"></div>`,
    });
    await page.waitForFunction(() => [...document.querySelectorAll("#__stage img")].every((i) => i.complete));
    await save(loc, "../docs/assets/readme-hero.png", 1920, 1080, { photo: true });
  }

  // GitHub social card.
  {
    const loc = await stage(page, {
      w: 1280, h: 640,
      html: `${defs}<div style="position:absolute;inset:0;background:#F8F7F4"></div>${SLAB("76%")}${SEAL("width:560px;right:-200px;top:-120px;opacity:.08")}
        <div style="position:absolute;left:88px;top:50%;transform:translateY(-50%);display:flex;align-items:center;gap:48px">
          <img src="/brand/app-icon-512.png" width="300" height="300" style="width:300px;height:300px;margin:-26px">
          <div style="color:#20223A;font-family:var(--font-sans)">
            <div style="font-family:var(--font-display);font-size:108px;line-height:1;font-weight:460;letter-spacing:-.02em">Semna<span style="color:#D84329">.</span></div>
            <div style="font-size:32px;line-height:1.3;margin-top:22px;max-width:560px;color:#20223A">Sign with your USB token on the Mac. Native on Apple Silicon, free and open source.</div>
            <div style="font-size:26px;margin-top:26px;color:#23287A;font-weight:600">semna.md</div>
          </div>
        </div>`,
    });
    await page.waitForFunction(() => [...document.querySelectorAll("#__stage img")].every((i) => i.complete));
    await save(loc, "../docs/assets/social-preview.png", 1280, 640);
  }
  await page.close();
}

// ---------- Open Graph cards, one per language ----------
for (const [locale, path] of [["ro", "/"], ["ru", "/ru"], ["en", "/en"]]) {
  const page = await ctx.newPage();
  await page.goto(base + path, { waitUntil: "networkidle" });
  const ring = await sealDefs(page);
  const title = await page.evaluate(() => document.querySelector("#hero-title .ink")?.textContent || "Semna");
  const defs = `<svg width="0" height="0" style="position:absolute"><defs><path id="__seal" d="${ring}" fill="#F8F5EF"/></defs></svg>`;
  const loc = await stage(page, {
    w: 1200, h: 630, cloneSelector: `[data-shot="hero"]`, cloneWidth: 760,
    html: `${defs}<div style="position:absolute;inset:0;background:#F8F7F4"></div>${SLAB("62%")}${SEAL("width:520px;right:-150px;top:-140px;opacity:.07")}
      <div style="position:absolute;left:72px;top:64px;width:530px;font-family:var(--font-sans);color:#20223A">
        <div style="display:flex;align-items:center;gap:14px"><img src="/brand/mark.svg" width="52" height="52"><span style="font-family:var(--font-display);font-size:40px;font-weight:500">Semna</span></div>
        <div style="font-family:var(--font-display);font-size:56px;line-height:1.05;font-weight:450;letter-spacing:-.02em;margin-top:48px">${title}<span style="color:#D84329">.</span></div>
        <div style="font-size:24px;color:#565A75;margin-top:28px;font-weight:600">semna.md</div>
      </div>
      <div data-slot style="position:absolute;left:640px;top:120px"></div>`,
  });
  await page.waitForFunction(() => [...document.querySelectorAll("#__stage img")].every((i) => i.complete));
  await save(loc, `public/og/og-${locale}.png`, 1200, 630);
  await page.close();
}

await browser.close();
