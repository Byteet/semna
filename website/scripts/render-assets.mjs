/**
 * Renders the brand images from the site's own HTML/CSS app illustrations, so the README, the social card
 * and the site look like one brand. Needs the built site running (npm run build && npm start).
 *
 *   node scripts/render-assets.mjs [baseUrl]
 *
 * Writes:
 *   public/og/og-{ro,ru,en}.png                    1200x630 Open Graph cards
 *   ../docs/assets/readme-hero.png                 1920x1080 README hero (background: scripts/assets/readme-linen.webp)
 *   ../docs/assets/features/<id>.png               1200x900 one per feature
 *   ../docs/assets/social-preview.png              1280x640 GitHub social card
 */
import { chromium } from "playwright";
import sharp from "sharp";
import { mkdirSync, readFileSync, statSync, writeFileSync } from "node:fs";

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
    for (const scale of [0.92, 0.86, 0.8, 0.75]) {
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

const README_BG = "data:image/webp;base64," + readFileSync("scripts/assets/readme-linen.webp").toString("base64");
/** The charcoal slab of the hero, with the stitched band (public/brand/stitch.svg) along its top edge. */
const SLAB = (left) =>
  `<div style="position:absolute;top:0;bottom:0;left:${left};right:0;background:radial-gradient(120% 90% at 20% 0%,#353030 0%,transparent 60%),linear-gradient(160deg,#262222,#121010)">` +
  `<div style="position:absolute;left:0;right:0;top:28px;height:26px;background:url(/brand/stitch.svg) repeat-x left center/auto 26px;opacity:.9"></div></div>`;
/** README features that use the real app (public/img/app, English, light). */
const REAL = { websites: "11-websites", "sign-pdf": "03-sign-pdf", batch: "04-sign-queued", "sign-files": "05-sign-progress", verify: "07-verify-valid", token: "14-token-panel", protect: "12-encrypt", history: "10-history" };
const SHOT = (state, style, lang = "en") =>
  `<img src="/img/app/${state}-${lang}-light-1600.webp" style="position:absolute;${style};height:auto;border-radius:14px;box-shadow:0 0 0 1px rgba(29,27,27,.12),0 40px 90px -30px rgba(12,10,10,.55),0 10px 26px -10px rgba(12,10,10,.3)">`;
const ROMB = (size) => `<span style="display:inline-block;width:${size}px;height:${size}px;background:#A3262A;transform:rotate(45deg);margin-left:${Math.round(size * 0.55)}px;vertical-align:${Math.round(size * 0.5)}px"></span>`;

// ---------- README and social: English ----------
{
  const page = await ctx.newPage();
  await page.goto(base + "/en", { waitUntil: "networkidle" });

  // Features: linen, charcoal slab on the right, the real app window (public/img/app, from the app's own capture
  // with the fictional test certificate). Websites keeps the HTML illustration, so no real site's icon appears.
  for (const id of FEATURES) {
    const real = REAL[id];
    const loc = await stage(page, real
      ? { w: 1200, h: 900, html: `<div style="position:absolute;inset:0;background:#F3EEE4"></div>${SLAB("58%")}${SHOT(real, "left:80px;top:50%;transform:translateY(-50%);width:1040px")}` }
      : { w: 1200, h: 900, cloneSelector: `[data-shot="${id}"]`, cloneWidth: 1040,
          html: `<div style="position:absolute;inset:0;background:#F3EEE4"></div>${SLAB("58%")}
            <div data-slot style="position:absolute;left:80px;top:50%;transform:translateY(-50%)"></div>` });
    await page.waitForFunction(() => [...document.querySelectorAll("#__stage img")].every((i) => i.complete && i.naturalWidth > 0));
    await save(loc, `../docs/assets/features/${id}.png`, 1200, 900, { photo: Boolean(real) });
  }

  // README hero: the real Sign window with a PDF, and the token panel over it, on linen with the embroidered sleeve.
  {
    const loc = await stage(page, {
      w: 1920, h: 1080,
      html: `<img src="${README_BG}" style="position:absolute;inset:0;width:100%;height:100%;object-fit:cover;object-position:70% 50%">
        ${SHOT("03-sign-pdf", "left:110px;top:90px;width:1180px")}
        ${SHOT("14-token-panel", "left:900px;top:440px;width:820px")}`,
    });
    await page.waitForFunction(() => [...document.querySelectorAll("#__stage img")].every((i) => i.complete && i.naturalWidth > 0));
    await save(loc, "../docs/assets/readme-hero.png", 1920, 1080, { photo: true });
  }

  // GitHub social card.
  {
    const loc = await stage(page, {
      w: 1280, h: 640,
      html: `<div style="position:absolute;inset:0;background:#F3EEE4"></div>${SLAB("76%")}
        <div style="position:absolute;left:88px;top:50%;transform:translateY(-50%);display:flex;align-items:center;gap:48px">
          <img src="/brand/app-icon-512.png" width="300" height="300" style="width:300px;height:300px;margin:-26px">
          <div style="color:#1D1B1B;font-family:var(--font-sans)">
            <div style="font-family:var(--font-display);font-size:108px;line-height:1;font-weight:460;letter-spacing:-.02em">Semna${ROMB(16)}</div>
            <div style="font-size:32px;line-height:1.3;margin-top:22px;max-width:560px;color:#1D1B1B">Sign with your USB token on the Mac. Native on Apple Silicon, free and open source.</div>
            <div style="font-size:26px;margin-top:26px;color:#A3262A;font-weight:600">semna.md</div>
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
  const title = await page.evaluate(() => (document.querySelector("h1")?.textContent || "Semna").replace(/\.\s*$/, ""));
  const loc = await stage(page, {
    w: 1200, h: 630,
    html: `<div style="position:absolute;inset:0;background:#F3EEE4"></div>${SLAB("62%")}
      <div style="position:absolute;left:72px;top:64px;width:530px;font-family:var(--font-sans);color:#1D1B1B">
        <div style="display:flex;align-items:center;gap:14px"><img src="/favicon.svg" width="52" height="52"><span style="font-family:var(--font-display);font-size:40px;font-weight:500">Semna</span></div>
        <div style="font-family:var(--font-display);font-size:56px;line-height:1.05;font-weight:450;letter-spacing:-.02em;margin-top:48px">${title}${ROMB(10)}</div>
        <div style="font-size:24px;color:#A3262A;margin-top:28px;font-weight:600">semna.md</div>
      </div>
      ${SHOT("03-sign-pdf", "left:640px;top:120px;width:760px", locale === "ro" ? "ro" : "en")}`,
  });
  await page.waitForFunction(() => [...document.querySelectorAll("#__stage img")].every((i) => i.complete));
  await save(loc, `public/og/og-${locale}.png`, 1200, 630);
  await page.close();
}

await browser.close();
