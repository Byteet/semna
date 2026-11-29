/**
 * Long-form content model shared by guides, troubleshooting pages and device pages.
 *
 * Inline text in `text`, `items`, `a` and `lede` supports a tiny markdown subset:
 *   **bold**   `code`   [label](https://external.example)   [label](@route)
 * `@route` links resolve to the current locale's URL:
 *   @home @guides @troubleshooting @devices @drivers @faq @security @privacy @terms @windows @linux
 *   @guides/<id>  @troubleshooting/<id>  @devices/<id>   (ids, not localized slugs)
 */
export type Locale = "ro" | "ru" | "en";

export type Block =
  /** A paragraph. */
  | { t: "p"; text: string }
  /** An ordered procedure the reader follows in this order. Feeds HowTo JSON-LD when the article sets `howTo`. */
  | { t: "steps"; items: string[] }
  /** Unordered list. */
  | { t: "list"; items: string[] }
  /** A Terminal command or a file path, shown monospaced with a copy affordance. */
  | { t: "code"; text: string }
  /** An error message exactly as the user sees it on screen (quote it verbatim, never paraphrase). */
  | { t: "error"; text: string; source?: string }
  /** A callout. */
  | { t: "note"; tone: "info" | "caution"; text: string }
  /** Renders the live driver facts for a device from docs/drivers.json (device pages only). */
  | { t: "driver"; device: string }
  /**
   * A real screenshot of the app, from public/img/app (scripts/cut-app-shots.mjs): `state` is the capture name,
   * e.g. "03-sign-pdf". Romanian pages show the Romanian interface, the others the English one, light or dark
   * following the reader's system. `alt` describes what the screenshot shows; `caption` is optional.
   */
  | { t: "shot"; state: string; alt: string; caption?: string };

export type Section = {
  /** Anchor id, ASCII kebab case, unique within the article. */
  id: string;
  /** H2 text. */
  h: string;
  blocks: Block[];
};

export type Article = {
  /** Localized URL slug, ASCII kebab case. */
  slug: string;
  /** H1. */
  title: string;
  /** <title> without the " | Semna" suffix. Aim for 45 to 60 characters. */
  metaTitle: string;
  /** Meta description, 140 to 160 characters. */
  description: string;
  /** One or two sentences under the H1 that answer the page's question directly. */
  lede: string;
  sections: Section[];
  /** Short Q and A pairs at the end of the page. Feed FAQPage JSON-LD. */
  faq?: { q: string; a: string }[];
  /** True when the page is a procedure: its `steps` blocks feed HowTo JSON-LD. */
  howTo?: boolean;
};

/** One article in all three languages. `related` holds ids from any collection, e.g. "guides/msign-mac". */
export type ArticleSet = {
  id: string;
  updated: string;
  related: string[];
  ro: Article;
  ru: Article;
  en: Article;
};

export type Collection = "guides" | "troubleshooting" | "devices";
