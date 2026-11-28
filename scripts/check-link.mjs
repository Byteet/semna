#!/usr/bin/env node
// Checks Semna's browser link the way msign.gov.md reaches it. Talks only to this Mac, sends no document,
// and prints counts and field names, never names or certificate contents.
import { execFileSync } from "node:child_process";
import https from "node:https";

// Usage: node scripts/check-link.mjs [site], for example https://business-sso.maib.md
const host = "localhost.cts.md", port = 18443, origin = process.argv[2] ?? "https://msign.gov.md";
console.log(`checking as: ${origin}`);
let ca;
try {
  ca = execFileSync("/usr/bin/security", ["find-certificate", "-a", "-c", host, "-p"], { encoding: "utf8", stdio: ["ignore", "pipe", "ignore"] });
} catch { ca = ""; }
console.log(`certificate in keychain: ${ca.includes("BEGIN CERTIFICATE") ? "yes" : "no, so website signing was never turned on"}`);

function get(path, accept) {
  return new Promise((resolve) => {
    const req = https.request({ host, port, path, method: "GET", ca: ca || undefined, timeout: 6000, headers: { Origin: origin, ...(accept ? { Accept: accept } : {}) } }, (res) => {
      const chunks = [];
      res.on("data", (c) => chunks.push(c));
      res.on("end", () => resolve({ status: res.statusCode, headers: res.headers, body: Buffer.concat(chunks).toString() }));
    });
    req.on("timeout", () => { req.destroy(new Error("timed out")); });
    req.on("error", (e) => resolve({ error: e.code ?? e.message }));
    req.end();
  });
}

const hello = await get("/hello");
if (hello.error) {
  console.log(`link: not reachable (${hello.error})`);
  if (hello.error === "ECONNREFUSED") console.log("nothing is listening on the port, so website signing is off or Semna is not running");
  process.exit(1);
}
console.log(`link: /hello answered ${hello.status}, CORS origin ${hello.headers["access-control-allow-origin"] ?? "none"}`);
if (hello.status === 401) { console.log("this site is not on Semna's allowed list, or Semna has not restarted since it was added"); process.exit(1); }

for (const [label, accept] of [["no preference", undefined], ["XML", "application/xml"], ["JSON", "application/json"]]) {
  const r = await get("/certificates?private_only=1&validated=1", accept);
  if (r.error) { console.log(`certificates (${label}): ${r.error}`); continue; }
  const count = (r.body.match(/certificateBase64/g) ?? []).length / (r.headers["content-type"]?.includes("xml") ? 2 : 1);
  console.log(`certificates (${label}): HTTP ${r.status}, ${r.headers["content-type"] ?? "no type"}, found ${count}${r.headers.error ? `, error: ${r.headers.error}` : ""}`);
}
