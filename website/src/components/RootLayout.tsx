import type { ReactNode } from "react";
import type { Locale } from "@/content/types";
import { HTML_LANG } from "@/i18n/routes";
import "@/app/globals.css";

/** Source Serif is only the wordmark now, all Latin letters ("Semna"). */
const PRELOAD: Record<Locale, string[]> = { ro: ["latin"], ru: ["latin"], en: ["latin"] };

export function RootLayout({ locale, children }: { locale: Locale; children: ReactNode }) {
  return (
    <html lang={HTML_LANG[locale]}>
      <head>
        {PRELOAD[locale].map((s) => (
          <link key={s} rel="preload" href={`/fonts/source-serif-4-${s}.woff2`} as="font" type="font/woff2" crossOrigin="" />
        ))}
      </head>
      <body>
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
