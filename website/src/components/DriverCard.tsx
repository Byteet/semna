import type { Locale } from "@/content/types";
import { archClass, driverFor, hostOf } from "@/data/drivers";
import { getDict } from "@/i18n";
import { href } from "@/i18n/routes";
import Link from "next/link";

/** Live driver facts for one device, from docs/drivers.json. Never shows a link the JSON does not hold. */
export function DriverCard({ device, locale }: { device: string; locale: Locale }) {
  const t = getDict(locale).drivers;
  const d = driverFor(device);
  if (!d) {
    return (
      <div className="driver-card">
        <p>{t.pending}</p>
        <p><Link className="text-link" href={href(locale, "drivers")}>{t.title}</Link></p>
      </div>
    );
  }
  const armText = (v: boolean | "unknown") => (v === true ? t.arm.yes : v === false ? t.arm.no : t.arm.unknown);
  const intelText = (v: boolean | "unknown") => (v === true ? t.intel.yes : v === false ? t.intel.no : t.intel.unknown);
  return (
    <div className="driver-card">
      <dl>
        <dt>{t.columns.driver}</dt>
        <dd>{d.vendor.split(" (")[0]}</dd>
        <dt>{t.columns.arm}</dt>
        <dd className={archClass(d.arm64)}>{armText(d.arm64)}</dd>
        <dt>{t.columns.intel}</dt>
        <dd className={archClass(d.x86_64)}>{intelText(d.x86_64)}</dd>
        <dt>{t.columns.path}</dt>
        <dd>
          {d.verified && d.macInstallPaths.length ? (
            d.macInstallPaths.map((p) => <div key={p}><code>{p}</code></div>)
          ) : (
            <span>{t.verifyOfficial}</span>
          )}
        </dd>
        <dt>{t.columns.source}</dt>
        <dd>
          {d.officialDownloadUrl ? (
            <a className="text-link" href={d.officialDownloadUrl} rel="noopener">{hostOf(d.officialDownloadUrl)}</a>
          ) : (
            <span>{t.noPublic}</span>
          )}
        </dd>
      </dl>
      {locale === "en" && d.notes && <p style={{ color: "var(--muted)", fontSize: "0.9rem" }}>{d.notes}</p>}
    </div>
  );
}
