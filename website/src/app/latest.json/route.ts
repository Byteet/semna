import { release } from "@/config/release";

/**
 * https://semna.md/latest.json, read by the app's update check (Sources/SemnaCore/UpdateCheck.swift).
 *
 * Built once at export time from src/config/release.ts, so it always matches the download button.
 * While `release` is null (no notarized release yet) every field is null and the app offers nothing.
 *
 *   {"version":"1.1.0","url":"https://semna.md/#download","notes":{"en":"…","ro":"…","ru":"…"},
 *    "minimumSystem":"15.0","sha256":"…"}
 *
 * The app compares `version` with its own, opens `url` in the browser when the user asks, and never installs
 * anything itself. Keep the field names stable: older copies of Semna read them.
 */
export const dynamic = "force-static";

type Notes = { en: string; ro: string; ru: string };

type LatestJSON = {
  version: string | null;
  url: string | null;
  notes: Notes | null;
  minimumSystem: string | null;
  sha256: string | null;
};

/** "26" becomes "26.0", so the app always reads a dotted version. */
function systemVersion(value: string): string {
  return value.includes(".") ? value : `${value}.0`;
}

/** Release notes are optional in release.ts. When present they must carry all three languages. */
function notesOf(value: unknown): Notes | null {
  if (!value || typeof value !== "object") return null;
  const n = value as Record<string, unknown>;
  return typeof n.en === "string" && typeof n.ro === "string" && typeof n.ru === "string"
    ? { en: n.en, ro: n.ro, ru: n.ru }
    : null;
}

function latest(): LatestJSON {
  if (!release) {
    return { version: null, url: null, notes: null, minimumSystem: null, sha256: null };
  }
  return {
    version: release.version,
    url: "https://semna.md/#download",
    notes: notesOf((release as { notes?: unknown }).notes),
    minimumSystem: systemVersion(release.minMacOS),
    sha256: release.sha256 || null,
  };
}

export function GET(): Response {
  return new Response(JSON.stringify(latest()), {
    headers: { "Content-Type": "application/json; charset=utf-8" },
  });
}
