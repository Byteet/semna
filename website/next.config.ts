import type { NextConfig } from "next";

/**
 * Fully static export (out/). No server, no image optimiser, no functions: Vercel serves files.
 * Redirects and security headers live in vercel.json, because `redirects()` and `headers()` do not
 * apply to a static export.
 */
const nextConfig: NextConfig = {
  output: "export",
  reactStrictMode: true,
  poweredByHeader: false,
  trailingSlash: false,
  images: { unoptimized: true },
  // Metadata in <head> for every agent, including answer engines.
  htmlLimitedBots: /.*/,
  experimental: {
    // Branded 404 for URLs outside the three locale root layouts.
    globalNotFound: true,
  },
};

export default nextConfig;
