import Link from "next/link";
import type { Locale } from "@/content/types";
import { SITE } from "@/config/site";
import { getDict } from "@/i18n";
import { href } from "@/i18n/routes";
import { PageHead } from "@/components/PageHead";

export function SoonView({ locale, os }: { locale: Locale; os: "windows" | "linux" }) {
  const t = getDict(locale);
  const d = t[os];
  return (
    <>
      <PageHead locale={locale} title={d.title} lede={d.lede} />
      <div className="wrap" style={{ paddingBottom: 112 }}>
        <p style={{ maxWidth: "44rem", color: "var(--muted)" }}>{d.body}</p>
        <div className="band-cta">
          <a className="btn btn-primary" href={SITE.releases} rel="noopener">{t.download.releases}<span className="dot" aria-hidden="true" /></a>
          <Link className="text-link" href={href(locale, "home")}>{t.home.platforms.mac.text}</Link>
        </div>
      </div>
    </>
  );
}
