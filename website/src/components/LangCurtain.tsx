"use client";
import { useEffect } from "react";

/**
 * Language switch: the page content fades out for a fifth of a second, then the other language loads and fades in
 * like any page (see `html[data-leave] main` in globals.css). Skipped for reduced motion and for modified clicks.
 */
export function LangCurtain() {
  useEffect(() => {
    const html = document.documentElement;
    const onClick = (e: MouseEvent) => {
      const a = (e.target as Element | null)?.closest?.("a[hreflang]") as HTMLAnchorElement | null;
      if (!a || e.defaultPrevented || e.button !== 0 || e.metaKey || e.ctrlKey || e.shiftKey || e.altKey) return;
      if (a.getAttribute("aria-current") === "true") return;
      if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) return;
      e.preventDefault();
      html.setAttribute("data-leave", "");
      window.setTimeout(() => window.location.assign(a.href), 220);
    };
    // Coming back through the back/forward cache shows the page as it was left: undo the fade.
    const onShow = (e: PageTransitionEvent) => {
      if (e.persisted) html.removeAttribute("data-leave");
    };
    document.addEventListener("click", onClick);
    window.addEventListener("pageshow", onShow);
    return () => {
      document.removeEventListener("click", onClick);
      window.removeEventListener("pageshow", onShow);
    };
  }, []);
  return null;
}
