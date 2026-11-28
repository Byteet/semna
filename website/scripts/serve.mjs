/**
 * Local preview of out/ that behaves like Vercel with vercel.json: clean URLs, the redirects and the
 * security headers (so CSP problems show up locally). Usage: node scripts/serve.mjs [port]
 */
import { createServer } from "node:http";
import { existsSync, readFileSync, statSync } from "node:fs";
import path from "node:path";

const root = path.resolve("out");
const port = Number(process.argv[2] || 4321);
const cfg = JSON.parse(readFileSync("vercel.json", "utf8"));
const TYPES = { ".html": "text/html; charset=utf-8", ".js": "text/javascript", ".css": "text/css", ".svg": "image/svg+xml", ".png": "image/png", ".ico": "image/x-icon", ".webp": "image/webp", ".avif": "image/avif", ".woff2": "font/woff2", ".xml": "application/xml", ".txt": "text/plain; charset=utf-8", ".json": "application/json" };

const toRegex = (src) => new RegExp("^" + src.replace(/:path\*/g, "(?<path>.*)").replace(/\(\.\*\)/g, ".*") + "$");

createServer((req, res) => {
  const url = new URL(req.url, "http://x");
  let p = decodeURIComponent(url.pathname);
  for (const r of cfg.redirects) {
    // Host conditions (www to apex) never match a local preview.
    if (r.has?.some((h) => h.type === "host" && h.value !== req.headers.host)) continue;
    const m = toRegex(r.source).exec(p);
    if (m) {
      const dest = r.destination.replace(":path*", m.groups?.path ?? "").replace(/\/$/, "") || "/";
      res.writeHead(308, { Location: dest });
      return res.end();
    }
  }
  if (p.length > 1 && p.endsWith("/")) { res.writeHead(308, { Location: p.slice(0, -1) }); return res.end(); }
  for (const h of cfg.headers) if (toRegex(h.source).test(p)) for (const { key, value } of h.headers) res.setHeader(key, value);
  const candidates = p === "/" ? ["index.html"] : [p, `${p}.html`, `${p}/index.html`];
  for (const c of candidates) {
    const f = path.join(root, c);
    if (f.startsWith(root) && existsSync(f) && statSync(f).isFile()) {
      res.writeHead(200, { "Content-Type": TYPES[path.extname(f)] || "application/octet-stream" });
      return res.end(readFileSync(f));
    }
  }
  res.writeHead(404, { "Content-Type": TYPES[".html"] });
  res.end(readFileSync(path.join(root, "404.html")));
}).listen(port, "127.0.0.1", () => console.log(`http://127.0.0.1:${port}`));
