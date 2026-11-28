/**
 * The download button reads only this file.
 *
 * While there is no notarized release, keep `release = null`: the site shows "coming soon" with links to
 * GitHub releases and to building from source.
 *
 * To publish a release, replace null with the object, for example:
 *
 *   export const release: Release | null = {
 *     version: "1.0.0",
 *     dmgUrl: "https://github.com/Byteet/semna/releases/download/v1.0.0/Semna-1.0.0.dmg",
 *     sha256: "<64 hex characters from `shasum -a 256 Semna-1.0.0.dmg`>",
 *     minMacOS: "26",
 *     arch: "Apple Silicon",
 *   };
 *
 * then `npm run build`. Nothing else needs to change (JSON-LD picks up the version and URL too).
 */
export type Release = {
  version: string;
  dmgUrl: string;
  sha256: string;
  minMacOS: "26";
  arch: "Apple Silicon";
};

export const release: Release | null = null;
