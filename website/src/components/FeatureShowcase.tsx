"use client";
import { useRef, useState, type KeyboardEvent, type ReactNode } from "react";

type Item = { id: string; name: string };

/** One feature in focus: an index of names, the app window and the copy for the selected one. */
export function FeatureShowcase({ items, panels, label }: { items: Item[]; panels: ReactNode[]; label: string }) {
  const [active, setActive] = useState(0);
  const tabs = useRef<(HTMLButtonElement | null)[]>([]);
  const onKey = (e: KeyboardEvent) => {
    const dir = e.key === "ArrowDown" || e.key === "ArrowRight" ? 1 : e.key === "ArrowUp" || e.key === "ArrowLeft" ? -1 : 0;
    if (!dir) return;
    e.preventDefault();
    const next = (active + dir + items.length) % items.length;
    setActive(next);
    tabs.current[next]?.focus();
  };
  return (
    <div className="features-grid">
      <div className="feature-index" role="tablist" aria-label={label} aria-orientation="vertical" onKeyDown={onKey}>
        {items.map((it, i) => (
          <button
            key={it.id}
            ref={(el) => { tabs.current[i] = el; }}
            id={`tab-${it.id}`}
            role="tab"
            type="button"
            className="feature-tab"
            aria-selected={i === active}
            aria-controls={`panel-${it.id}`}
            tabIndex={i === active ? 0 : -1}
            onClick={() => setActive(i)}
          >
            {it.name}
          </button>
        ))}
      </div>
      <div>
        {panels.map((p, i) => (
          <div
            key={items[i].id}
            id={`panel-${items[i].id}`}
            role="tabpanel"
            aria-labelledby={`tab-${items[i].id}`}
            className="feature-panel"
            hidden={i !== active}
          >
            {p}
          </div>
        ))}
      </div>
    </div>
  );
}
