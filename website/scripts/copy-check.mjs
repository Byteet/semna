/**
 * Copy check for visitor text: fails on em/en dashes, double hyphens, semicolons, cedilla ş ţ,
 * arrows, emojis and "alternative to MoldSign" positioning in the built HTML (text only, scripts and
 * styles removed). Run after `npm run build`.
 */
import { readdirSync, readFileSync, statSync } from "node:fs";
import path from "node:path";

const files = [];
(function walk(d) {
  for (const f of readdirSync(d)) {
    const p = path.join(d, f);
    if (statSync(p).isDirectory()) walk(p);
    else if (p.endsWith(".html")) files.push(p);
  }
})("out");

const RULES = [
  [/—/, "em dash"], [/–/, "en dash"], [/(?<![-\w])--(?![-\w])/, "double hyphen"], [/;/, "semicolon"],
  [/[şţŞŢ]/, "cedilla s/t"], [/[→↗➔⟶]|(?<!«[^»]{0,200})»|›/, "arrow"], [/(?![©®™])\p{Extended_Pictographic}/u, "emoji"],
  [/alternativ[ăa] (la )?MoldSign|альтернатив\S* MoldSign|MoldSign alternative/i, "positioning"],
];
let bad = 0;
for (const f of files) {
  const html = readFileSync(f, "utf8")
    .replace(/<script[\s\S]*?<\/script>/g, " ")
    .replace(/<style[\s\S]*?<\/style>/g, " ")
    .replace(/<(code|pre)[\s\S]*?<\/\1>/g, " ");
  const decode = (s) => s.replace(/&amp;/g, "&").replace(/&quot;/g, '"').replace(/&#x27;|&#39;/g, "'").replace(/&lt;/g, "<").replace(/&gt;/g, ">");
  const text = decode(html.replace(/<[^>]+>/g, " "));
  const metas = decode([...html.matchAll(/<(?:title)>([^<]*)<|content="([^"]*)"/g)].map((m) => m[1] || m[2] || "").join(" "));
  for (const [re, name] of RULES) {
    for (const src of [text, metas]) {
      const m = re.exec(src);
      if (m) {
        bad++;
        console.log(`${f}: ${name}: …${src.slice(Math.max(0, m.index - 50), m.index + 30).replace(/\s+/g, " ")}…`);
        break;
      }
    }
  }
}
console.log(bad ? `${bad} problem(s)` : `copy check passed (${files.length} pages)`);
process.exit(bad ? 1 : 0);
