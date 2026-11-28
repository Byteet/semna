import type { Locale } from "@/content/types";
import { driverFor, hostOf } from "@/data/drivers";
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
  const arm = d.arm64 === true ? t.arm.yes : d.arm64 === false ? t.arm.no : t.arm.unknown;
  const armClass = d.arm64 === true ? "arm-yes" : d.arm64 === false ? "arm-no" : "arm-unknown";
  return (
    <div className="driver-card">
      <dl>
        <dt>{t.columns.driver}</dt>
        <dd>{d.vendor.split(" (")[0]}</dd>
        <dt>{t.columns.arm}</dt>
        <dd className={armClass}>{arm}</dd>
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
