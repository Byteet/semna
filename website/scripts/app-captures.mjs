/**
 * The app captures the site publishes, shared by scripts/cut-app-shots.mjs and scripts/cut-app-crops.mjs.
 * 06-sign-signed is left out on purpose: its Saved panel shows a local folder path.
 */
export const STATES = [
  "01-sign-empty", "02-sign-notoken", "03-sign-pdf", "04-sign-queued", "05-sign-progress", "07-verify-valid", "10-history", "11-websites",
  "12-encrypt", "14-token-panel",
  // The walkthrough on the home page (src/content/walkthrough.ts). Missing captures are skipped.
  "20-sign-pin-sheet", "21-sign-signed", "22-sign-xades-file", "23-sign-cades", "24-verify-altered", "25-verify-unsigned", "26-verify-p7m",
  "27-encrypt-password", "28-decrypt", "29-shred", "30-website-consent", "31-website-pin", "32-token-change-pin", "33-token-saved-pin",
  "34-history-search",
];

/**
 * Separate windows (the website approval windows, Settings), captured at 2x at their own size. They are cut
 * at full and half width as <state>-<lang>-<scheme>-{lg,sm}.{avif,webp}, with their sizes in src/data/app-windows.json,
 * and the walkthrough floats them over a main window capture at the same scale.
 */
export const WINDOWS = ["30-website-consent", "31-website-pin", "35-settings"];

/**
 * Captures that show the wrong screen (the Romanian dark run caught Verify instead of these two). They are not
 * published, so pages show the light capture in dark mode until a new capture with the right screen is cut.
 */
export const BROKEN = ["ro-dark-02-sign-notoken", "ro-dark-11-websites"];
