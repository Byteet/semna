# semna.md

The public website for Semna, a static Next.js site in Romanian (at `/`), Russian (`/ru`) and English (`/en`).
It has no backend, no cookies, no analytics and no third party requests. Fonts are self hosted.

## Run and build

Requires Node 20 or later.

```sh
npm install
npm run dev          # http://localhost:3000 with live reload
npm run build        # static export into out/
npm start            # serves out/ on http://127.0.0.1:4321 with the redirects and headers from vercel.json
```

Checks:

```sh
npm run typecheck                      # TypeScript
node scripts/copy-check.mjs            # after a build: no dashes, semicolons, cedilla ş ţ, arrows or emojis in visitor text
node scripts/shoot.mjs http://127.0.0.1:4321 / /ru /en     # full page screenshots into .scratch/shots
```

## Deploy

Vercel serves the static export. `vercel.json` holds the redirects (`/ro/*` to `/*`, `/ghid` to `/ghiduri`
and the Russian and English equivalents), the security headers (CSP, frame-ancestors none, nosniff,
Permissions-Policy, HSTS) and cache rules. Set the project's root directory to `website`.

## Where things live

| What | Where |
| --- | --- |
| Download button state | `src/config/release.ts`. `null` shows "coming soon". Fill in `version`, `dmgUrl` and `sha256` to switch it on |
| Site and company details | `src/config/site.ts` |
| Interface copy, home page, privacy and terms | `src/i18n/ro.ts`, `ru.ts`, `en.ts` (same shape) |
| Guides, troubleshooting, devices | `src/content/articles/<collection>/<id>.ts`, one file per page with all three languages |
| Security, switching from MoldSign, qualified signature, open source pages, FAQ | `src/content/pages/*.ts`, `src/content/faq.ts` |
| Driver facts | read at build time from `../docs/drivers.json` by `src/data/drivers.ts` |
| URL segments per language | `src/i18n/routes.ts` and `scripts/gen-routes.mjs` (regenerates `src/app/(ro|ru|en)`) |
| Brand mark, icon SVGs, stitched divider | `scripts/gen-brand.mjs` (same geometry as the app's `BrandMark.swift`), then `scripts/build-icons.mjs` for favicons and PNGs. Palette and rules: `../docs/brand.md` |
| Open Graph cards, README and social images | `scripts/render-assets.mjs` (needs `npm start` running) |

Adding an article: create the file in its collection folder. `npm run build` picks it up
(`scripts/gen-content-index.mjs` runs before every build). Inline links use `[label](@guides/<id>)` style
references, resolved to the right language.

The guides hub carries the anchors the repository README links to: `#sign-pdf`, `#sign-files`, `#verify`,
`#websites`, `#token`, `#batch`, `#protect`, `#history`.

## Images

- App screenshots are real captures in `public/img/app` (cut by `scripts/cut-app-shots.mjs`), with a fictional test
  certificate only. Pages refer to them by state name (`03-sign-pdf`, `14-token-panel`, ...) through `AppShot` in
  `src/components/Media.tsx`, so new captures replace them by file name.
- Separate windows (the website approval windows, Settings) are cut by the same script at their own size
  (`<state>-<lang>-<scheme>-{sm,lg}`), with their sizes in `src/data/app-windows.json`. Captures that show the wrong
  screen are listed as `BROKEN` in `scripts/app-captures.mjs` and are not published.
- Close-ups (the token card) are cut by `scripts/cut-app-crops.mjs` from the same captures, served by `AppCrop`.
- The home page walkthrough (`src/content/walkthrough.ts`, `src/components/Walkthrough.tsx`) lists every task as
  chapters of steps on those captures. A step whose capture is not published yet falls back or is left out, so new
  captures appear after `node scripts/cut-app-shots.mjs <folder>` and a build.
- There are no photographs on the site and in the README images: everything shown is the app.
- The embroidery appears as the stitched band at the top of the footer (and the 404).
- The Byteet logo in `public/brand` comes from the Byteet brand assets.
