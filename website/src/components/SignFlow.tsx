"use client";
import { useEffect, useRef, useState, type ReactNode } from "react";

type Step = { title: string; text: string };

/**
 * The signing flow, one real screenshot per stage. On wide screens the screenshot stays pinned while the steps
 * scroll past, and a running stitch along the steps is sewn in red up to the stage in view. On phones each step
 * carries its own screenshot. Without JavaScript every step and the first screenshot are visible.
 */
export function SignFlow({ steps, shots, label }: { steps: Step[]; shots: ReactNode[]; label: string }) {
  const [active, setActive] = useState(0);
  const listRef = useRef<HTMLOListElement>(null);

  useEffect(() => {
    const list = listRef.current;
    if (!list) return;
    const items = [...list.querySelectorAll<HTMLElement>("[data-step]")];
    const io = new IntersectionObserver(
      (entries) => {
        for (const e of entries) if (e.isIntersecting) setActive(Number((e.target as HTMLElement).dataset.step));
      },
      { rootMargin: "-38% 0px -58% 0px" },
    );
    items.forEach((el) => io.observe(el));

    let raf = 0;
    const onScroll = () => {
      cancelAnimationFrame(raf);
      raf = requestAnimationFrame(() => {
        const r = list.getBoundingClientRect();
        const mid = window.innerHeight / 2;
        const p = Math.min(1, Math.max(0, (mid - r.top) / r.height));
        list.style.setProperty("--p", p.toFixed(3));
      });
    };
    onScroll();
    window.addEventListener("scroll", onScroll, { passive: true });
    window.addEventListener("resize", onScroll);
    return () => {
      io.disconnect();
      cancelAnimationFrame(raf);
      window.removeEventListener("scroll", onScroll);
      window.removeEventListener("resize", onScroll);
    };
  }, []);

  return (
    <div className="flow">
      <ol ref={listRef} className="flow-steps" aria-label={label}>
        {steps.map((s, i) => (
          <li key={s.title} data-step={i} className="flow-step" aria-current={i === active ? "step" : undefined}>
            <h3>{s.title}</h3>
            <p>{s.text}</p>
            <div className="flow-inline">{shots[i]}</div>
          </li>
        ))}
      </ol>
      <div className="flow-stage">
        <div className="flow-frame">
          {shots.map((shot, i) => (
            <div key={i} className="flow-shot" data-on={i === active}>
              {shot}
            </div>
          ))}
        </div>
      </div>
    </div>
  );
}
