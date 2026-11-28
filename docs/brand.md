# Semna brand: "Ie"

## Why Ie

Semna signs documents with the USB token every Moldovan company and many citizens already carry. The
identity takes its colours and its one ornament from the *ie*, the embroidered linen blouse of Moldova:
charcoal and red thread on undyed linen, with gold for the finest work, and geometric cross-stitch motifs
(the rhombus, the eight point star) sewn in bands across the shoulder and sleeve (the *altiță*). It says
"made here, for here" without flags or folklore costume. And it is nothing like the blue, white and
orange-red look of other signing tools.

The mark is a signature sewn in thread: a single crimson thread starts at a stitched rhombus, writes a
tall loop and a small loop like a hand signing, and passes through the eye of a gold needle. Signing and
embroidery are the same gesture here: a line drawn by hand that stays. No circle badge, no underline, no
"x" before the name, no blue.

## Colours

| Token | Light | Dark | Use |
| --- | --- | --- | --- |
| Charcoal thread (ink, text) | `#1D1B1B` | `#F3EEE4` (text) | Text, icon plate, dark bands, footer |
| Linen (canvas) | `#F3EEE4` | `#171515` | Page ground |
| Linen light (panel, paper) | `#FAF7F1` | `#221F1F` | Panels, cards, alternate bands |
| Linen deep (inspector, code) | `#EAE3D6` | `#1D1B1B` | The app's inspector column, code blocks |
| Hairline | `#DDD4C4` | `#3A3434` | Rules, borders |
| Undyed wool (muted text) | `#6E6259` | `#B0A69C` | Secondary text |
| Embroidery red (accent) | `#A3262A` | text `#E86E74`, fill `#B8343A` | Primary buttons, selection, links on hover, the rhombus full stop |
| Red pressed | `#8C1F23` | `#A52D33` | Button hover/pressed |
| Gold thread | `#C99A2E` | `#D9AE4A` | Plug, stitches, marks. Never text on linen |
| Gold text | `#7A5A12` | `#D9AE4A` | Gold when it must be read on linen |
| Success | `#2A7044` | `#4FC488` | Valid, connected |
| Caution | `#9C4A08` | `#F59E4B` | Expiring, needs attention |
| Error | `#9E1F63` (plum) | `#F27DB5` | Errors. Plum, never the brand red, and always with an icon and words |

The red is deep and slightly cool (hue about 358°). Never let it drift toward orange: other Moldovan
signing tools use an orange-red. Lighter red for dark mode is `#E86E74`, still crimson, not coral.

Rules:

- One accent. Red is for the main action and small marks (the rhombus full stop, the active tab). Gold is
  thread: it stitches, it does not shout. Never put red and gold text next to each other.
- Errors are plum (`#9E1F63` / `#F27DB5`) so a red button and an error never look alike. Caution is
  burnt orange, success is green: three hues, all distinct from the brand red and the gold.
- Text on red uses linen `#FAF7F1` (or white in the app). Text on gold uses charcoal.

### Contrast (WCAG 2.2)

| Pair | Ratio | Passes |
| --- | --- | --- |
| Charcoal `#1D1B1B` on linen `#F3EEE4` | 14.8 : 1 | AAA |
| Wool `#6E6259` on linen `#F3EEE4` | 5.1 : 1 | AA text |
| Red `#A3262A` on linen `#F3EEE4` | 6.3 : 1 | AA text |
| Linen `#FAF7F1` on red `#A3262A` (buttons) | 6.9 : 1 | AA text |
| White on red `#A3262A` (app selection) | 7.3 : 1 | AAA |
| Gold text `#7A5A12` on linen | 5.5 : 1 | AA text |
| Gold `#C99A2E` on linen | 2.2 : 1 | decoration only |
| Gold `#C99A2E` on charcoal `#1D1B1B` | 6.7 : 1 | AA text |
| App gold `#A07416` on panel `#FAF7F1` | 3.9 : 1 | AA UI (3 : 1) |
| Success `#2A7044` / caution `#9C4A08` / error `#9E1F63` on linen | 5.2 / 5.4 / 6.4 : 1 | AA text |
| Linen `#F3EEE4` on dark canvas `#171515` | 15.7 : 1 | AAA |
| Wool `#B0A69C` on `#171515` | 7.6 : 1 | AAA |
| Red `#E86E74` on `#171515` | 6.0 : 1 | AA text |
| Linen `#FAF7F1` on red `#B8343A` (dark buttons) | 5.5 : 1 | AA text |
| Gold `#D9AE4A` on `#171515` | 8.8 : 1 | AAA |
| Success / caution / error dark on `#171515` | 8.3 / 8.6 / 7.3 : 1 | AAA |

## The mark

One continuous thread, one needle, one knot, on a linen plate.

- **Thread:** crimson `#A3262A`, one weight, round caps and joins. Starts at the knot, rises into a tall
  loop (a cursive l), sweeps down and right, makes a small loop (a cursive e), climbs to the needle and passes
  through its eye, leaving a short tail beyond it. It is drawn under the needle, so it shows through the eye.
- **Needle:** gold (`#EBCB72` to `#A97D1C`), lying diagonally at the top right, eye end up. Straight shoulder,
  tapered point, a capsule eye. No other metal colour.
- **Knot:** the start point is the `knot` motif (5 × 5, below): red stitches around a gold heart, drawn as X
  stitches at full size and as a solid red rhombus with a gold heart in the small variant.
- **Plate:** linen squircle (superellipse n = 5, 824 units wide in the 1024 grid, 100 to 924), gradient
  `#F8F3EA` to `#E6DDCC`, a fine weave (warp and weft every 4 units) from 256 px up, soft drop shadow and a
  light rim. The flat tile (UI, favicon) is `#FAF7F1` with a charcoal hairline at 14% (20% in the small
  variant) so it keeps its edge on linen pages and sidebars.
- **Geometry** (1024 grid, y down) lives in `website/scripts/gen-brand.mjs` (`SPEC`) and
  `Sources/SemnaCore/BrandMark.swift` (`full`, `small`), with identical numbers. Full: thread width 20, knot
  cell 19 centred at (214, 642), needle from (902, 228) to (668, 462), half width 17, eye 64 × 19 centred 44
  from the eye end.

### Variants and sizes

| Variant | Where | What changes |
| --- | --- | --- |
| Full | App icon from 64 px up, UI marks from 40 pt, OG and social cards | Two loops, thread 20, stitched knot, weave from 256 px, thread highlight |
| Small | Icon 16 and 32 px, favicons, toolbar, menu bar and header marks under 40 pt | One loop, thread 60, solid rhombus knot, wider needle (half width 32), no weave, no highlight |

- Minimum sizes: full 64 px (icon) or 40 pt (UI); small 16 px. Below 16 px use nothing.
- Clear space: keep at least a quarter of the mark's width free around the tile (around the glyph, the height
  of the knot).
- `BrandMark.draw(in:rect:style:)` picks the variant from the size (`detail` defaults to `side >= 40`).
  Styles: `.icon` (the .icns), `.tile` (flat plate for the app's toolbar and headers, light or dark),
  `.glyph` (thread and needle only, light grounds only: the red thread is too dark on charcoal).
- The .icns has no dark variant (it has no appearance slots). Dark, Clear and Tinted come from the layered
  Liquid Glass icon, below.

### Don't

- No circle or badge around the mark, no underline under the signature, no "x" before it, no blue.
- Don't split the thread into pieces, change its weight along the way, or add a second thread.
- Don't draw the thread over the needle's eye: it passes under, through the eye.
- Don't recolour: thread red, needle gold, plate linen. On charcoal use the tile, not the bare glyph.
- Don't stretch it, rotate it, add text inside the plate, or set the full variant below 64 px.
- Don't redraw it by hand or trace a generated image. Change the numbers in the two sources together.

### Files

- Sources: `docs/assets/icon.svg` (full), `docs/assets/icon-small.svg` (small), generated by
  `website/scripts/gen-brand.mjs`.
- `Resources/AppIcon.icns` is rendered by `scripts/make-icon.swift` from `BrandMark.swift`, which also draws the
  in-app mark (`SemnaMark` in `Sources/Semna/Theme.swift`).
- Exports: `docs/assets/icon.png` (256), `website/public/favicon.svg|ico`, `apple-touch-icon.png`,
  `icon-512.png`, `brand/app-icon-256|512.png`, `brand/mark.svg` (glyph), `brand/mark-tile.svg` (tile).

### Liquid Glass icon

From macOS 26 the system draws app icons as Liquid Glass and takes a layered Icon Composer document.
`Resources/Semna.icon` is that document; macOS 15 keeps using `AppIcon.icns`.

- **Layers** (front to back): needle, knot (gold heart over red stitches), thread. The linen plate is the
  document fill (`#F8F3EA` to `#E6DDCC`), not a layer. Each layer has glass on, specular, a neutral shadow and no
  translucency, so the thread and needle stand off the cloth. No weave or drawn highlights: the glass supplies
  the light.
- **Geometry:** the full variant only. The SVGs in `Semna.icon/Assets` come from
  `.build/make-icon --layers Resources/Semna.icon/Assets`, from `BrandMark.swift`, with strokes outlined. The
  plate rect (100 to 924) is the 1024 canvas, and the three groups are scaled to 90% so the needle's eye end clears
  the system's rounder corner. Never edit the SVGs by hand; change `BrandMark.swift` and regenerate.
- **Appearances:** Dark puts the plate on charcoal (`#2E2A2A` to `#161414`) and lifts the thread and the knot's red
  to `#C9474D`, so the red holds on charcoal; the needle stays gold. Mono (used by the Clear and Tinted styles) makes
  the thread and the red stitches white, the needle 85% and the gold heart 70% grey, so the signature is the
  brightest stroke in every style.
- **Build:** `scripts/compile-icon.sh <app>` (called by `build-app.sh` and `release.sh`) runs
  `xcrun actool Resources/Semna.icon --compile <app>/Contents/Resources --app-icon Semna --platform macosx
  --target-device mac --minimum-deployment-target 15.0 --output-partial-info-plist …` into `Assets.car`.
  `Info.plist` names it with `CFBundleIconName` = `Semna`, next to `CFBundleIconFile` = `AppIcon`.
- **Check** every style without touching system settings:
  `ictool Resources/Semna.icon --export-image --output-file out.png --platform macOS --rendition <Default|Dark|ClearLight|ClearDark|TintedLight|TintedDark> --width 512 --height 512 --scale 1`
  (`ictool` is in `Xcode.app/Contents/Applications/Icon Composer.app/Contents/Executables`). Icon Composer opens
  the file too, but if it saves the document, compare its `icon.json` against the one in the repository before you keep it.

## Cross-stitch

Everything that stitches (the knot in the mark, the website dividers, the app's token card) draws from the
same grids. One character is one stitch on a square grid:

- `R` red, `G` gold, `L` linen, `.` bare cloth.
- A stitch is an X: two diagonal strokes from 18% to 82% of the cell, stroke width 28 to 30% of the cell,
  round caps. Stitch colours: red `#B8343A` (or `#BE3A40` on the dark band stripe), gold `#C99A2E`, linen `#F3EEE4`.
- Grid unit: one cell = 19 units of the 1024 icon grid for the knot; 3 px in the website divider; on the
  app's token card about 2.5 to 3 pt, so a band is roughly 30 to 40 pt tall. Never smaller than 2 px per cell.

The motifs:

```
romb (7×7)        star, eight point (9×9)   cross (3×3)   knot (5×5)
...G...           R...R...R                 .G.           ..R..
..G.G..           .R..R..R.                 GGG           .RGR.
.G.R.G.           ..R.R.R..                 .G.           RGGGR
G.RRR.G           ...RRR...                               .RGR.
.G.R.G.           RRRRGRRRR                               ..R..
..G.G..           ...RRR...
...G...           ..R.R.R..
                  .R..R..R.
                  R...R...R
```

An *altiță* (band) is a row of motifs on a common centre line, 2 bare cells between them, with a dotted gold
border (`G.G.G.…`) one bare row above and below. The website's card band is
`romb, cross, star, cross, romb, cross, star, cross, romb, cross, star, cross, romb`; the divider tile is
`romb, cross`. The mark's knot is the `knot` motif.
The exact grids live in `website/scripts/gen-brand.mjs` (exported to `website/src/components/brand/geometry.ts`)
and in `BrandMark.motifs` in `Sources/SemnaCore/BrandMark.swift`.

### The token card

Charcoal cloth (`#2E2A2A` to `#161414` with a fine weave), a USB token glyph in gold and the holder's name in linen,
an altiță across the full width, then the validity: "Valid until" with the date, the days left in gold, and
a line of 36 stitches where the time left is sewn in gold (`#D9AE4A`), turning red (`#E86E74`) under 30 days,
and the time used is bare thread (linen at 16%).

## On the website

- Type: Source Serif 4 for headings (weight 450 to 520), the system sans for text.
- The full stop of a headline is a small red rhombus (the romb's heart). Active nav items and tabs carry the
  same rhombus. Primary buttons are red with linen text; on hover a gold rhombus is stitched in after the label.
- The stitched divider (`public/brand/stitch.svg`) appears at the top of the hero's charcoal slab, the top of
  the footer and on the 404, nowhere else. Steps are joined by a running stitch (dashed red line).
- The header mark signs itself again on hover (the thread is redrawn from the knot to the needle); the
  language curtain and the 404 write the thread in the same way.
- Photographs: charcoal linen with a red and gold sleeve band, undyed linen with an embroidered band and a
  fountain pen. Generated, no people, no logos, no text.
