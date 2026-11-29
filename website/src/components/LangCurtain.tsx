"use client";
import { useEffect } from "react";

/**
 * Language switch transition: the charcoal curtain covers the page while the thread signs, then the other language loads
 * and the curtain lifts (the pre-paint script in RootLayout sets data-arrive from the referrer, so no
 * storage is used). Skipped for reduced motion and for modified clicks.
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
      html.removeAttribute("data-arrive");
      html.setAttribute("data-leave", "");
      window.setTimeout(() => window.location.assign(a.href), 820);
    };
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
