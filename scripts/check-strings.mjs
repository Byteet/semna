#!/usr/bin/env node
// Fails when UI text is missing a translation, or when a key used in code does not exist.
import { readFileSync, readdirSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const root = join(dirname(fileURLToPath(import.meta.url)), "..");
const dir = join(root, "Sources/Semna");
const table = readFileSync(join(dir, "Strings.swift"), "utf8");
const entry = /^\s*"([\w.]+)":\s*\[("(?:[^"\\]|\\.)*"),\s*("(?:[^"\\]|\\.)*"),\s*("(?:[^"\\]|\\.)*")\],\s*$/gm;
const keys = new Map();
for (const m of table.matchAll(entry)) keys.set(m[1], [m[2], m[3], m[4]].map((s) => JSON.parse(s)));

const problems = [];
// A repeated key compiles, then crashes the app when the table first loads.
const seen = new Set();
for (const m of table.matchAll(entry)) {
  if (seen.has(m[1])) problems.push(`${m[1]}: defined twice`);
  seen.add(m[1]);
}
// Same in every language by nature: brand terms, acronyms, words shared with English.
const sameAllowed = new Set(["pin.puk", "pin.placeholder", "nav.token", "history.document", "sign.format", "verify.format", "cert.key"]);
const formats = (s) => (s.match(/%[@d]/g) ?? []).join();
const cyrillic = /[\u0400-\u04FF]/;
for (const [key, [en, ro, ru]] of keys) {
  if (!en || !ro || !ru) problems.push(`${key}: empty translation`);
  if (formats(en) !== formats(ro) || formats(en) !== formats(ru)) problems.push(`${key}: placeholders differ`);
  for (const [lang, v] of [["en", en], ["ro", ro], ["ru", ru]]) {
    if (/[—;]/.test(v)) problems.push(`${key} (${lang}): em dash or semicolon`);
  }
  if (!sameAllowed.has(key) && !key.endsWith("filename")) {
    if (cyrillic.test(ru) === false && /[A-Za-z]{4}/.test(en) && !/^[A-Z0-9 ,%@().-]+$/.test(ru)) problems.push(`${key}: Russian has no Cyrillic`);
    if (ro === en && /[a-z]{3} [a-z]{3}/.test(en)) problems.push(`${key}: Romanian equals English`);
  }
}

const dynamic = ["nav.", "shred.", "activity.outcome.", "activity.reason.", "layout.step.", "layout.tool.", "layout.history.filter."];
const used = new Set();
for (const f of readdirSync(dir).filter((n) => n.endsWith(".swift"))) {
  if (f === "Strings.swift") continue;
  const src = readFileSync(join(dir, f), "utf8");
  for (const m of src.matchAll(/\btr\("([\w.]+)"/g)) used.add(m[1]);
  for (const m of src.matchAll(/\btr\(\w+\.\w+ \? "([\w.]+)" : "([\w.]+)"/g)) { used.add(m[1]); used.add(m[2]); }
}
for (const k of used) if (!keys.has(k)) problems.push(`${k}: used in code but not defined`);
for (const p of dynamic) if (![...keys.keys()].some((k) => k.startsWith(p))) problems.push(`${p}*: dynamic family missing`);

// Sentences the core library raises must have translations, or the UI would show English.
const core = join(root, "Sources/SemnaCore");
const english = new Set([...keys.values()].map((v) => v[0]));
for (const f of readdirSync(core).filter((n) => n.endsWith(".swift"))) {
  const src = readFileSync(join(core, f), "utf8");
  for (const m of src.matchAll(/SemnaError\.(?:refused|io)\("([^"\\]+)"\)/g)) {
    if (!english.has(m[1]) && !m[1].includes("\\(")) problems.push(`core text not translated: ${m[1]}`);
  }
}

if (problems.length) { console.error(problems.join("\n")); process.exit(1); }
console.log(`ok: ${keys.size} strings in English, Romanian and Russian, ${used.size} used directly in code`);
