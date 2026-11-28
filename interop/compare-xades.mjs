#!/usr/bin/env node
// Fails when Semna's XAdES differs in shape from MoldSign's: elements, attributes, order, fixed values.
// Generated ids, digests, base64 and times are ignored, because they differ on every signature.
import { readFileSync } from "node:fs";

const shape = (path) =>
  [...readFileSync(path, "utf8").matchAll(/<(\/?)([\w:.-]+)((?:\s+[\w:.-]+="[^"]*")*)\s*(\/?)>/g)].map((m) => {
    const attrs = [...m[3].matchAll(/([\w:.-]+)="([^"]*)"/g)]
      .map(([, k, v]) => `${k}=${v.replace(/[0-9a-f]{8}-[0-9a-f-]{27}/g, "U")}`)
      .sort();
    return `${m[1]}${m[2]}${attrs.length ? " " + attrs.join(" ") : ""}`;
  });

const [a, b] = process.argv.slice(2).map(shape);
for (let i = 0; i < Math.max(a.length, b.length); i++) {
  if (a[i] !== b[i]) {
    console.error(`differs at element ${i}:\n  MoldSign: ${a[i]}\n  Semna:    ${b[i]}`);
    process.exit(1);
  }
}
console.log(`same shape, ${a.length} tags`);
