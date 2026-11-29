"use client";
import {
  BadgeCheck, ChevronLeft, ChevronRight, Eraser, FileSignature, FileText, Files, FileCode2, Globe, History, KeyRound, Laptop, Lock,
  MousePointer2, Pause, Play, SquareTerminal,
} from "lucide-react";
import Link from "next/link";
import { useCallback, useEffect, useRef, useState, type CSSProperties, type KeyboardEvent } from "react";
import type { ShotSources, WindowSources } from "./Media";

/** Capture size: the window at 2x. Boxes and points in the steps use these pixels. */
const W = 2360;
const H = 1560;

type Box = [number, number, number, number];
export type WalkStepView = {
  title: string;
  text: string;
  state?: string;
  pre?: string;
  box?: Box;
  cursor?: boolean;
  at?: [number, number];
  drop?: string;
  sheet?: WindowSources;
  term?: string[];
};
export type WalkChapterView = {
  id: string;
  icon: keyof typeof ICONS;
  label: string;
  guide: { href: string; label: string };
  shots: Record<string, ShotSources>;
  steps: WalkStepView[];
};
type Labels = { chapters: string; pause: string; play: string; prev: string; next: string };

const ICONS = {
  pdf: FileSignature, batch: Files, files: FileCode2, verify: BadgeCheck, encrypt: Lock, shred: Eraser,
  websites: Globe, token: KeyRound, history: History, mac: Laptop, terminal: SquareTerminal,
};

/** Step length in ms: longer when a file is dropped first or a terminal line is typed. */
const duration = (s: WalkStepView) => (s.pre ? 6200 : s.term ? 5600 : 4800);
const pct = (n: number, of: number) => `${((n / of) * 100).toFixed(3)}%`;

/** Phone view: zoom into the step's box so the part of the window it talks about is readable. */
function zoom(box?: Box): CSSProperties {
  if (!box) return { "--s": 1, "--tx": "0%", "--ty": "0%" } as CSSProperties;
  const [x, y, w, h] = box;
  const s = Math.min(2.4, Math.max(1, Math.min(W / w, H / h) * 0.82));
  const cx = (x + w / 2) / W;
  const cy = (y + h / 2) / H;
  const clamp = (v: number) => Math.min(0, Math.max(1 - s, v));
  return { "--s": s.toFixed(3), "--tx": `${(clamp(0.5 - s * cx) * 100).toFixed(2)}%`, "--ty": `${(clamp(0.5 - s * cy) * 100).toFixed(2)}%` } as CSSProperties;
}

function Shot({ s, alt, role, eager, sizes, w = W, h = H }: { s: ShotSources; alt: string; role: string; eager: boolean; sizes: string; w?: number; h?: number }) {
  return (
    <picture className="wt-shot" data-role={role}>
      {s.darkAvif && <source media="(prefers-color-scheme: dark)" type="image/avif" srcSet={s.darkAvif} sizes={sizes} />}
      {s.darkWebp && <source media="(prefers-color-scheme: dark)" type="image/webp" srcSet={s.darkWebp} sizes={sizes} />}
      <source type="image/avif" srcSet={s.avif} sizes={sizes} />
      {/* eslint-disable-next-line @next/next/no-img-element */}
      <img src={s.src} srcSet={s.webp} sizes={sizes} alt={role === "off" ? "" : alt} width={w} height={h} loading={eager ? "eager" : "lazy"} fetchPriority={eager ? "high" : undefined} decoding="async" />
    </picture>
  );
}

/**
 * Every task Semna does, as chapters of steps shown on real captures of the app. A step rings the part of the window
 * it is about (the phone view zooms into it), a pointer glides and clicks, files are dropped on the window. Steps
 * advance on their own while the walkthrough is on screen and stop on hover, focus or the pause button. Under reduced
 * motion nothing moves by itself and each step is a still frame. All step text is in the page for readers and crawlers.
 */
export function Walkthrough({ chapters, labels, sizes }: { chapters: WalkChapterView[]; labels: Labels; sizes: string }) {
  const [ch, setCh] = useState(0);
  const [st, setSt] = useState(0);
  const [inView, setInView] = useState(false);
  const [held, setHeld] = useState(false);
  const [stopped, setStopped] = useState(false);
  const [reduced, setReduced] = useState(false);
  const [started, setStarted] = useState(false);
  const rootRef = useRef<HTMLDivElement>(null);
  const barRef = useRef<HTMLDivElement>(null);
  const tabRefs = useRef<(HTMLButtonElement | null)[]>([]);
  const cursorAt = useRef<[number, number]>([1480, 1180]);

  const chapter = chapters[ch];
  const step = chapter.steps[st];
  const playing = started && inView && !held && !stopped && !reduced;

  useEffect(() => {
    const mq = window.matchMedia("(prefers-reduced-motion: reduce)");
    const set = () => setReduced(mq.matches);
    set();
    mq.addEventListener("change", set);
    setStarted(true);
    const el = rootRef.current;
    const io = el ? new IntersectionObserver(([e]) => setInView(e.isIntersecting), { threshold: 0.35 }) : null;
    if (el && io) io.observe(el);
    return () => {
      mq.removeEventListener("change", set);
      io?.disconnect();
    };
  }, []);

  const go = useCallback((c: number, s: number) => {
    setCh(c);
    setSt(s);
  }, []);
  const next = useCallback(() => {
    if (st + 1 < chapter.steps.length) setSt(st + 1);
    else go((ch + 1) % chapters.length, 0);
  }, [st, ch, chapter.steps.length, chapters.length, go]);
  const prev = () => {
    if (st > 0) setSt(st - 1);
    else {
      const c = (ch - 1 + chapters.length) % chapters.length;
      go(c, chapters[c].steps.length - 1);
    }
  };

  // Mark which ends of the chapter bar can still scroll, so the bar fades there.
  useEffect(() => {
    const bar = barRef.current;
    if (!bar) return;
    const mark = () => {
      const start = bar.scrollLeft > 4;
      const end = bar.scrollLeft + bar.clientWidth < bar.scrollWidth - 4;
      if (start || end) bar.dataset.more = start && end ? "both" : start ? "start" : "end";
      else delete bar.dataset.more;
    };
    mark();
    const ro = new ResizeObserver(mark);
    ro.observe(bar);
    bar.addEventListener("scroll", mark, { passive: true });
    return () => {
      ro.disconnect();
      bar.removeEventListener("scroll", mark);
    };
  }, []);

  // Keep the active chapter in view inside the scrolling bar, without scrolling the page.
  useEffect(() => {
    const bar = barRef.current;
    const tab = tabRefs.current[ch];
    if (!bar || !tab) return;
    const left = tab.offsetLeft - (bar.clientWidth - tab.offsetWidth) / 2;
    bar.scrollTo({ left, behavior: reduced ? "auto" : "smooth" });
  }, [ch, reduced]);

  const onTabKey = (e: KeyboardEvent<HTMLButtonElement>) => {
    const n = chapters.length;
    const k = e.key === "ArrowRight" ? (ch + 1) % n : e.key === "ArrowLeft" ? (ch - 1 + n) % n : e.key === "Home" ? 0 : e.key === "End" ? n - 1 : -1;
    if (k < 0) return;
    e.preventDefault();
    go(k, 0);
    tabRefs.current[k]?.focus();
  };

  // Pointer: glides from where it last was to this step's target.
  const target: [number, number] | null = step.cursor ? step.at ?? (step.box ? [step.box[0] + step.box[2] / 2, step.box[1] + step.box[3] / 2] : null) : null;
  const from = cursorAt.current;
  useEffect(() => {
    if (target) cursorAt.current = target;
  });

  const key = `${ch}-${st}`;
  const ringDelay = step.pre ? "2.2s" : "0.35s";
  // Phones zoom into a floating window, or into its top (title, warning, details) when it is tall.
  const sheetBox: Box | undefined = step.sheet
    ? [(W - step.sheet.w) / 2, (H - step.sheet.h) / 2, step.sheet.w, Math.min(step.sheet.h, (step.sheet.w * H) / W)]
    : undefined;
  const style = { "--dur": `${duration(step)}ms`, "--ring-delay": ringDelay, ...zoom(sheetBox ?? step.box) } as CSSProperties;
  const terminal = chapter.id === "terminal";

  return (
    <div
      ref={rootRef}
      className="wt"
      style={style}
      data-paused={playing ? undefined : "true"}
      data-motion={reduced ? "reduced" : undefined}
      onPointerEnter={(e) => e.pointerType === "mouse" && setHeld(true)}
      onPointerLeave={() => setHeld(false)}
      onFocus={(e) => (e.target as Element).matches?.(":focus-visible") && setHeld(true)}
      onBlur={(e) => !e.currentTarget.contains(e.relatedTarget as Node) && setHeld(false)}
    >
      <div ref={barRef} className="wt-chapters" role="tablist" aria-label={labels.chapters}>
        {chapters.map((c, i) => {
          const Icon = ICONS[c.icon];
          return (
            <button
              key={c.id}
              ref={(el) => { tabRefs.current[i] = el; }}
              id={`wt-tab-${c.id}`}
              type="button"
              role="tab"
              aria-selected={i === ch}
              aria-controls={`wt-panel-${c.id}`}
              tabIndex={i === ch ? 0 : -1}
              onClick={() => go(i, 0)}
              onKeyDown={onTabKey}
            >
              <Icon size={17} strokeWidth={1.8} aria-hidden="true" />
              <span>{c.label}</span>
            </button>
          );
        })}
      </div>

      <div className="wt-stage">
        <div className="wt-window" data-terminal={terminal || undefined}>
          <div className="wt-canvas">
            {terminal ? (
              <div className="wt-term" aria-hidden="true">
                <div className="wt-term-bar"><i /><i /><i /><span>zsh</span></div>
                <div className="wt-term-body">
                  {chapter.steps.slice(0, st + 1).flatMap((s, i) =>
                    (s.term ?? []).map((line, j) => (
                      <p key={`${i}-${j}`} className={i === st ? "typing" : undefined} style={{ "--i": j } as CSSProperties}>
                        <span className="wt-prompt">%</span><span className="wt-line">{line}</span>
                      </p>
                    )),
                  )}
                  <p><span className="wt-prompt">%</span><span className="wt-caret" /></p>
                </div>
              </div>
            ) : (
              Object.entries(chapter.shots).map(([state, s], i) => {
                const role = state === step.state ? (step.pre ? "main-late" : "main") : state === step.pre ? "pre" : "off";
                return (
                  <Shot
                    key={role === "off" || role === "main" ? state : `${state}-${key}`}
                    s={s}
                    alt={`${chapter.label}: ${step.title}`}
                    role={role}
                    eager={ch === 0 && i < 2}
                    sizes={sizes}
                  />
                );
              })
            )}
            {step.sheet && (
              <div key={`sheet-${key}`} className="wt-sheet" style={{ width: pct(step.sheet.w, W) }}>
                <Shot s={step.sheet} w={step.sheet.w} h={step.sheet.h} alt={`${chapter.label}: ${step.title}`} role="sheet" eager={false} sizes={`(min-width: 1260px) ${Math.round((1180 * step.sheet.w) / W)}px, ${Math.round((100 * step.sheet.w) / W)}vw`} />
              </div>
            )}
            {step.box && !step.sheet && (
              <span
                key={`ring-${key}`}
                className="wt-ring"
                aria-hidden="true"
                style={{ left: pct(step.box[0], W), top: pct(step.box[1], H), width: pct(step.box[2], W), height: pct(step.box[3], H) }}
              />
            )}
            {step.drop && (
              <span
                key={`drop-${key}`}
                className="wt-drop"
                aria-hidden="true"
                style={step.box ? ({ "--dx": pct(step.box[0] + step.box[2] / 2, W), "--dy": pct(step.box[1] + step.box[3] / 2, H) } as CSSProperties) : undefined}
              >
                <FileText size={18} strokeWidth={1.6} />
                <span>{step.drop}</span>
                <MousePointer2 className="wt-drop-pointer" size={22} strokeWidth={1.4} />
              </span>
            )}
            {target && (
              <span
                key={`cursor-${key}`}
                className="wt-cursor"
                aria-hidden="true"
                style={{ "--fx": pct(from[0], W), "--fy": pct(from[1], H), "--x": pct(target[0], W), "--y": pct(target[1], H) } as CSSProperties}
              >
                <MousePointer2 size={24} strokeWidth={1.4} />
              </span>
            )}
          </div>
        </div>
      </div>

      <div className="wt-foot">
        {chapters.map((c, ci) => (
          <div key={c.id} id={`wt-panel-${c.id}`} role="tabpanel" aria-labelledby={`wt-tab-${c.id}`} hidden={ci !== ch} className="wt-panel">
            <h3 className="visually-hidden">{c.label}</h3>
            <ol className="wt-steps" style={{ "--n": c.steps.length } as CSSProperties}>
              {c.steps.map((s, i) => {
                const on = ci === ch && i === st;
                return (
                  <li key={s.title} aria-current={on ? "step" : undefined} data-done={ci === ch && i < st ? "true" : undefined}>
                    <button type="button" className="wt-step" onClick={() => go(ci, i)}>
                      <span className="wt-track" aria-hidden="true">
                        <span className="wt-fill" key={on ? key : "idle"} onAnimationEnd={on ? next : undefined} />
                      </span>
                      <span className="wt-num" aria-hidden="true">{i + 1}</span>
                      <span className="wt-title">{s.title}</span>
                    </button>
                    <p className="wt-text" data-title={s.title}>{s.text}</p>
                  </li>
                );
              })}
            </ol>
          </div>
        ))}
        <div className="wt-meta">
          <Link className="wt-guide" href={chapter.guide.href}>{chapter.guide.label}</Link>
          <div className="wt-controls">
            <button type="button" className="wt-icon" onClick={prev} aria-label={labels.prev}><ChevronLeft size={18} aria-hidden="true" /></button>
            {!reduced && (
              <button type="button" className="wt-icon" onClick={() => setStopped(!stopped)} aria-label={stopped ? labels.play : labels.pause} aria-pressed={stopped}>
                {stopped ? <Play size={16} aria-hidden="true" /> : <Pause size={16} aria-hidden="true" />}
              </button>
            )}
            <button type="button" className="wt-icon" onClick={next} aria-label={labels.next}><ChevronRight size={18} aria-hidden="true" /></button>
          </div>
        </div>
      </div>
    </div>
  );
}
