import type { Locale } from "@/content/types";
import { release } from "@/config/release";
import { SITE } from "@/config/site";
import { getDict } from "@/i18n";
import { GithubIcon } from "./icons";

/** The one download control. Driven only by src/config/release.ts. */
export function Download({ locale, compact = false, requirements = true }: { locale: Locale; compact?: boolean; requirements?: boolean }) {
  const t = getDict(locale).download;
  if (release) {
    return (
      <div className="download">
        <div className="row">
          <a className="btn btn-primary" href={release.dmgUrl}>
            {t.available} {release.version}
          </a>
          {!compact && (
            <a className="btn btn-quiet" href={SITE.repo} rel="noopener">
              <GithubIcon size={18} /> {t.github}
            </a>
          )}
        </div>
        {requirements && <p className="note">{t.requirements}</p>}
        {!compact && (
          <details>
            <summary>{t.checksum}</summary>
            <code>{release.sha256}</code>
          </details>
        )}
      </div>
    );
  }
  return (
    <div className="download">
      <div className="row">
        <a className="btn btn-primary" href={SITE.releases} rel="noopener">
          {t.soonLabel} <span className="tag">{t.soonTag}</span>
        </a>
        {!compact && (
          <a className="btn btn-quiet" href={SITE.buildFromSource} rel="noopener">
            <GithubIcon size={18} /> {t.source}
          </a>
        )}
      </div>
      <p className="note">
        {t.soonNote}{requirements ? ` ${t.requirements}.` : ""}
      </p>
    </div>
  );
}
