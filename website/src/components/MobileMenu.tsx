"use client";
import Link from "next/link";
import { useEffect, useRef, useState } from "react";
import type { Locale } from "@/content/types";
import { GithubIcon, MenuIcon, XIcon } from "./icons";
import { LangSwitch, type Alternates } from "./LangSwitch";
import { Mark, Seal } from "./Mark";

type Item = { key: string; href: string; label: string; current: boolean };

export function MobileMenu({
  items, labels, homeHref, locale, alternates, repo,
}: {
  items: Item[];
  labels: { menu: string; close: string; language: string; home: string };
  homeHref: string;
  locale: Locale;
  alternates: Alternates;
  repo: string;
}) {
  const [open, setOpen] = useState(false);
  const closeRef = useRef<HTMLButtonElement>(null);
  const openRef = useRef<HTMLButtonElement>(null);

  useEffect(() => {
    if (!open) return;
    const prev = document.body.style.overflow;
    document.body.style.overflow = "hidden";
    closeRef.current?.focus();
    const onKey = (e: KeyboardEvent) => e.key === "Escape" && setOpen(false);
    window.addEventListener("keydown", onKey);
    return () => {
      document.body.style.overflow = prev;
      window.removeEventListener("keydown", onKey);
      openRef.current?.focus();
    };
  }, [open]);

  return (
    <>
      <button ref={openRef} type="button" className="menu-button" aria-expanded={open} aria-controls="menu-panel" onClick={() => setOpen(true)}>
        <MenuIcon />
        {labels.menu}
      </button>
      <div id="menu-panel" className="menu-panel" data-open={open} role="dialog" aria-modal="true" aria-label={labels.menu} inert={!open}>
        <Seal className="menu-seal" />
        <div className="bar">
          <Link className="brand" href={homeHref} aria-label={labels.home} onClick={() => setOpen(false)}>
            <Mark className="brand-mark" tone="cream" />
            <span className="brand-name">Semna</span>
          </Link>
          <button ref={closeRef} type="button" className="menu-button" onClick={() => setOpen(false)}>
            <XIcon />
            {labels.close}
          </button>
        </div>
        <nav aria-label={labels.menu}>
          <ul>
            {items.map((i) => (
              <li key={i.key}>
                <Link href={i.href} aria-current={i.current ? "page" : undefined} onClick={() => setOpen(false)}>
                  {i.label}
                </Link>
              </li>
            ))}
          </ul>
        </nav>
        <div className="menu-foot">
          <LangSwitch locale={locale} alternates={alternates} label={labels.language} />
          <a href={repo} rel="noopener" style={{ display: "inline-flex", gap: 10, alignItems: "center", textDecoration: "none" }}>
            <GithubIcon /> GitHub
          </a>
        </div>
      </div>
    </>
  );
}
