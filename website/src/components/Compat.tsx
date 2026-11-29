import Link from "next/link";
import type { Locale } from "@/content/types";
import { DEVICE_DRIVER, DEVICE_DRIVERS, archClass } from "@/data/drivers";
import { getDict } from "@/i18n";
import { articleHref } from "@/i18n/routes";
import { articles } from "@/lib/content";

/** Token compatibility at a glance, from docs/drivers.json: one row per device page, Apple Silicon and Intel. */
export function Compat({ locale }: { locale: Locale }) {
  const t = getDict(locale);
  const label = (v: boolean | "unknown", m: { yes: string; no: string; unknown: string }) => (v === true ? m.yes : v === false ? m.no : m.unknown);
  const rows = articles("devices").map((a) => {
    const d = DEVICE_DRIVERS.find((x) => x.id === DEVICE_DRIVER[a.id]);
    return { id: a.id, href: articleHref(locale, "devices", a[locale].slug), name: d ? d.tokenNames.slice(0, 2).join(", ") : a[locale].title, arm: d?.arm64 ?? "unknown", intel: d?.x86_64 ?? "unknown" };
  });
  return (
    <table className="compat">
      <thead>
        <tr>
          <th scope="col">{t.home.tokens.device}</th>
          <th scope="col">{t.drivers.columns.arm}</th>
          <th scope="col">{t.drivers.columns.intel}</th>
        </tr>
      </thead>
      <tbody>
        {rows.map((r) => (
          <tr key={r.id}>
            <th scope="row"><Link href={r.href}>{r.name}</Link></th>
            <td className={archClass(r.arm)}>{label(r.arm, t.drivers.arm)}</td>
            <td className={archClass(r.intel)}>{label(r.intel, t.drivers.intel)}</td>
          </tr>
        ))}
      </tbody>
    </table>
  );
}
