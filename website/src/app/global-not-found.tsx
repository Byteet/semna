import type { Metadata } from "next";
import "./globals.css";
import { getDict } from "@/i18n";
import { Mark } from "@/components/Mark";

export const metadata: Metadata = {
  title: "404 | Semna",
  robots: { index: false, follow: true },
};

/** One page for every unknown URL: Romanian first, then Russian and English. */
export default function GlobalNotFound() {
  const ro = getDict("ro").notFound, ru = getDict("ru").notFound, en = getDict("en").notFound;
  return (
    <html lang="ro">
      <body>
        <main className="nf">
          <div>
            <Mark className="seal" detail animated />
            <span className="stitch-band" aria-hidden="true" />
            <h1>{ro.title}<span className="stop">.</span></h1>
            <p>{ro.text}</p>
            <p style={{ marginTop: 32, display: "flex", gap: 20, justifyContent: "center", flexWrap: "wrap" }}>
              <a className="btn btn-primary" href="/">{ro.cta}<span className="dot" aria-hidden="true" /></a>
              <a className="text-link" href="/ru" lang="ru">{ru.cta}</a>
              <a className="text-link" href="/en" lang="en">{en.cta}</a>
            </p>
          </div>
        </main>
      </body>
    </html>
  );
}
