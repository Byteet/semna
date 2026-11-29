import { existsSync, readFileSync } from "node:fs";
import path from "node:path";

/**
 * Token driver facts, read at build time from the repository's docs/drivers.json (the same file the README
 * and the app's driver guide rely on). This module only runs on the server during `next build`.
 *
 * Rules the pages follow:
 *  - a download link is shown only when `officialDownloadUrl` is set in the JSON (never invented here)
 *  - `verified: false` means paths and architecture are shown as "check on the official page"
 *  - token names that refer to the electronic ID card are hidden: Semna does not claim ID card support
 */
export type DriverInfo = {
  id: string;
  vendor: string;
  tokenNames: string[];
  libraryFiles: string[];
  macInstallPaths: string[];
  officialDownloadUrl: string | null;
  arm64: boolean | "unknown";
  /** Intel slice. Semna is universal (macOS 15 or later), so on an Intel Mac it loads x86_64 drivers. */
  x86_64: boolean | "unknown";
  notes?: string;
  verified: boolean;
};

/** Device page id (website) to driver id (docs/drivers.json). */
export const DEVICE_DRIVER: Record<string, string> = {
  epass2003: "feitian-epass2003",
  "safenet-etoken": "safenet",
  bit4id: "bit4id",
  idprime: "thales-idprime",
  cryptomate64: "acs-acos5",
};

const ID_CARD = /(id card|identitate|eid|buletin)/i;

function load(): DriverInfo[] {
  const file = path.join(process.cwd(), "..", "docs", "drivers.json");
  if (!existsSync(file)) return [];
  try {
    const raw = JSON.parse(readFileSync(file, "utf8")) as Partial<DriverInfo>[];
    return raw
      .filter((d) => typeof d.id === "string" && typeof d.vendor === "string")
      .map((d) => ({
        id: d.id!,
        vendor: d.vendor!,
        tokenNames: (d.tokenNames ?? []).filter((n) => !ID_CARD.test(n)),
        libraryFiles: d.libraryFiles ?? [],
        macInstallPaths: d.macInstallPaths ?? [],
        officialDownloadUrl: typeof d.officialDownloadUrl === "string" && /^https:\/\//.test(d.officialDownloadUrl) ? d.officialDownloadUrl : null,
        arm64: d.arm64 === true || d.arm64 === false ? d.arm64 : "unknown",
        x86_64: d.x86_64 === true || d.x86_64 === false ? d.x86_64 : "unknown",
        notes: d.notes,
        verified: d.verified === true,
      }));
  } catch {
    return [];
  }
}

export const DRIVERS: DriverInfo[] = load();

export const driverFor = (deviceId: string): DriverInfo | undefined =>
  DRIVERS.find((d) => d.id === (DEVICE_DRIVER[deviceId] ?? deviceId));

/** The MoldSign bundle entry is shown as a note, not as a device row. */
export const DEVICE_DRIVERS = DRIVERS.filter((d) => d.id !== "moldsign-native-lib");
export const MOLDSIGN_BUNDLE = DRIVERS.find((d) => d.id === "moldsign-native-lib");

/** CSS class for an architecture value. */
export const archClass = (v: boolean | "unknown") => (v === true ? "arm-yes" : v === false ? "arm-no" : "arm-unknown");

export const hostOf = (url: string) => {
  try {
    return new URL(url).host;
  } catch {
    return url;
  }
};
