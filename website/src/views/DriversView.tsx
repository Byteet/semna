import Link from "next/link";
import type { Locale } from "@/content/types";
import { DEVICE_DRIVER, DEVICE_DRIVERS, MOLDSIGN_BUNDLE, archClass, hostOf } from "@/data/drivers";
import { getDict } from "@/i18n";
import { articleHref } from "@/i18n/routes";
import { findArticle } from "@/lib/content";
import { PageHead } from "@/components/PageHead";
import { Info, TriangleAlert } from "lucide-react";

export function DriversView({ locale }: { locale: Locale }) {
  const t = getDict(locale).drivers;
  const armText = (v: boolean | "unknown") => (v === true ? t.arm.yes : v === false ? t.arm.no : t.arm.unknown);
  const intelText = (v: boolean | "unknown") => (v === true ? t.intel.yes : v === false ? t.intel.no : t.intel.unknown);
  const deviceOf = (driverId: string) => {
    const dev = Object.entries(DEVICE_DRIVER).find(([, v]) => v === driverId)?.[0];
    const a = dev ? findArticle("devices", dev) : undefined;
    return a ? articleHref(locale, "devices", a[locale].slug) : null;
  };
  return (
    <>
      <PageHead locale={locale} title={t.title} lede={t.lede} />
      <div className="wrap" style={{ paddingBottom: 112 }}>
        <div className="callout caution" style={{ maxWidth: "46rem", marginTop: 0, marginBottom: 40 }}>
          <TriangleAlert size={20} aria-hidden="true" />
          <p>{t.caution}</p>
        </div>
        {DEVICE_DRIVERS.length === 0 ? (
          <p className="callout"><Info size={20} aria-hidden="true" /> {t.pending}</p>
        ) : (
          <table className="drivers">
            <thead>
              <tr>
                <th scope="col">{t.columns.device}</th>
                <th scope="col">{t.columns.driver}</th>
                <th scope="col">{t.columns.arm}</th>
                <th scope="col">{t.columns.intel}</th>
                <th scope="col">{t.columns.path}</th>
                <th scope="col">{t.columns.source}</th>
              </tr>
            </thead>
            <tbody>
              {DEVICE_DRIVERS.map((d) => {
                const page = deviceOf(d.id);
                return (
                  <tr key={d.id}>
                    <td data-label={t.columns.device}>
                      <strong>{d.tokenNames.slice(0, 2).join(", ")}</strong>
                      {page && <div><Link className="text-link" href={page}>{t.deviceLink}</Link></div>}
                    </td>
                    <td data-label={t.columns.driver}>
                      {d.vendor.split(" (")[0]}
                      <div>{d.libraryFiles.slice(0, 2).map((f) => <code key={f} style={{ marginRight: 6 }}>{f}</code>)}</div>
                    </td>
                    <td data-label={t.columns.arm} className={archClass(d.arm64)}>{armText(d.arm64)}</td>
                    <td data-label={t.columns.intel} className={archClass(d.x86_64)}>{intelText(d.x86_64)}</td>
                    <td data-label={t.columns.path}>
                      {d.verified ? d.macInstallPaths.slice(0, 2).map((p) => <div key={p}><code>{p}</code></div>) : t.verifyOfficial}
                    </td>
                    <td data-label={t.columns.source}>
                      {d.officialDownloadUrl ? (
                        <a className="text-link" href={d.officialDownloadUrl} rel="noopener">{hostOf(d.officialDownloadUrl)}</a>
                      ) : (
                        t.noPublic
                      )}
                    </td>
                  </tr>
                );
              })}
            </tbody>
          </table>
        )}
        {MOLDSIGN_BUNDLE && (
          <p className="compare-note" style={{ marginTop: 32 }}>{t.bundleNote}</p>
        )}
        <section style={{ marginTop: 56, maxWidth: "46rem" }} aria-labelledby="check">
          <h2 id="check" style={{ fontSize: "1.8rem", marginBottom: 14 }}>{t.check}</h2>
          <p style={{ color: "var(--muted)" }}>{t.checkText}</p>
        </section>
      </div>
    </>
  );
}
