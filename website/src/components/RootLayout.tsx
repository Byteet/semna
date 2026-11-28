import type { ReactNode } from "react";
import type { Locale } from "@/content/types";
import { HTML_LANG } from "@/i18n/routes";
import "@/app/globals.css";

const PRELOAD: Record<Locale, string[]> = {
  ro: ["latin", "latin-ext"],
  ru: ["latin", "cyrillic"],
  en: ["latin"],
};

/**
 * Pre-paint guard, the only inline script: if we arrived from the same site in another language, start
 * with the curtain down so it can lift (see LangCurtain). Reads the referrer, stores nothing.
 */
const ARRIVE = `try{var r=document.referrer,l=function(p){var s=p.split("/")[1];return s==="ru"||s==="en"?s:"ro"};if(r&&!matchMedia("(prefers-reduced-motion: reduce)").matches){var u=new URL(r);if(u.origin===location.origin&&l(u.pathname)!==l(location.pathname))document.documentElement.setAttribute("data-arrive","")}}catch(e){}`;

export function RootLayout({ locale, children }: { locale: Locale; children: ReactNode }) {
  return (
    <html lang={HTML_LANG[locale]}>
      <head>
        {PRELOAD[locale].map((s) => (
          <link key={s} rel="preload" href={`/fonts/source-serif-4-${s}.woff2`} as="font" type="font/woff2" crossOrigin="" />
        ))}
      </head>
      <body>
        <script dangerouslySetInnerHTML={{ __html: ARRIVE }} />
        {children}
      </body>
    </html>
  );
}

export const rootMetadata = {
  icons: {
    icon: [
      { url: "/favicon.ico", sizes: "48x48" },
      { url: "/favicon.svg", type: "image/svg+xml" },
    ],
    apple: "/apple-touch-icon.png",
  },
  formatDetection: { telephone: false, email: false, address: false },
};

export const rootViewport = {
  themeColor: [
    { media: "(prefers-color-scheme: light)", color: "#f4f2ec" },
    { media: "(prefers-color-scheme: dark)", color: "#151310" },
  ],
  colorScheme: "light dark" as const,
};
