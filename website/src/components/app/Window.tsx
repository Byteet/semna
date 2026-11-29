import type { ReactNode } from "react";
import type { Dict } from "@/i18n";
import { Check, ChevronDown, Signature, Wrench } from "lucide-react";
import { Mark } from "../Mark";

type UI = Dict["ui"];
export type Mode = keyof UI["modes"];
const MODES: Mode[] = ["sign", "verify", "history", "websites"];

/**
 * A stylized Semna window (not a screenshot) in the app's current layout: a glass toolbar with the mark, the
 * four modes, the token chip and the Tools menu; then the canvas on the left and the inspector on the right,
 * with the primary action pinned at the bottom of the inspector. Sized in em off the container width, so it
 * scales as one picture. Below 560 px of container the inspector folds into a bar, as in a narrow app window.
 * Decorative: the copy next to it carries the meaning.
 */
export function Window({ ui, mode, title, subtitle, children, inspector, footer, overlay, chipOpen, actions, id }: {
  ui: UI;
  /** The selected segment. Null for a tool screen (Encrypt, Secure delete). */
  mode: Mode | null;
  title: string;
  subtitle?: string;
  children: ReactNode;
  inspector?: ReactNode;
  /** The inspector's pinned footer, usually the full-width primary button. */
  footer?: ReactNode;
  overlay?: ReactNode;
  chipOpen?: boolean;
  /** Buttons on the right of the canvas heading (Clear, Add files, a search field). */
  actions?: ReactNode;
  id?: string;
}) {
  return (
    <div className="win-wrap" data-shot={id}>
      <div className="win" aria-hidden="true">
        <div className="win-bar">
          <div className="win-lead">
            <span className="win-lights"><i /><i /><i /></span>
            <span className="win-word"><Mark className="win-mark" /><b>Semna</b></span>
          </div>
          <div className="win-seg glass">
            {MODES.map((m) => <span key={m} className={m === mode ? "on" : undefined}>{ui.modes[m]}</span>)}
          </div>
          <div className="win-trail">
            <span className={`win-chip glass${chipOpen ? " open" : ""}`}>
              <TokenGlyph />
              <span className="name">{ui.chipName}</span>
              <i className="dot" />
            </span>
            <span className="win-tools glass">
              <Wrench strokeWidth={1.8} />
              <span className="name">{ui.tools}</span>
              <ChevronDown className="chev" strokeWidth={2} />
            </span>
          </div>
        </div>
        <div className="win-body">
          <div className="win-canvas">
            <div className="win-head">
              <span className="win-romb" />
              <div>
                <div className="win-title">{title}</div>
                {subtitle && <div className="win-sub">{subtitle}</div>}
              </div>
              {actions && <div className="win-head-actions">{actions}</div>}
            </div>
            <div className="win-content">{children}</div>
          </div>
          {(inspector || footer) && (
            <aside className="win-insp">
              <div className="win-insp-body">{inspector}</div>
              {footer && <div className="win-insp-foot">{footer}</div>}
            </aside>
          )}
        </div>
        {footer && (
          <div className="win-compact">
            <span className="w-secondary small">{ui.options}</span>
            <div className="win-compact-act">{footer}</div>
          </div>
        )}
        {overlay}
      </div>
    </div>
  );
}

/** One group of the inspector: a short title in wool, its controls, a hairline before the next. */
export function ISection({ title, children }: { title?: string; children: ReactNode }) {
  return (
    <div className="i-sec">
      {title && <div className="i-title">{title}</div>}
      {children}
    </div>
  );
}

export function IToggle({ label, on = true, hint }: { label: string; on?: boolean; hint?: string }) {
  return (
    <div className="i-toggle">
      <div><span>{label}</span>{hint && <small>{hint}</small>}</div>
      <span className={`w-toggle${on ? "" : " off"}`} />
    </div>
  );
}

export function IRow({ label, value }: { label: string; value: ReactNode }) {
  return (
    <div className="i-row"><span className="w-label">{label}</span><span>{value}</span></div>
  );
}

/** A segmented control. `full` spans the inspector with the selection in red, as the app's format pickers. */
export function ISeg({ options, on = 0, full }: { options: string[]; on?: number; full?: boolean }) {
  return (
    <span className={`w-seg${full ? " full" : ""}`}>{options.map((o, i) => <span key={o} className={i === on ? "on" : undefined}>{o}</span>)}</span>
  );
}

/** The signing progress as the inspector shows it: a check for each finished step, a spinner on the current one. */
export function ISteps({ items, active, activeLabel }: { items: string[]; active: number; activeLabel?: string }) {
  return (
    <ol className="i-steps">
      {items.map((s, i) => (
        <li key={s} className={i < active ? "done" : i === active ? "active" : undefined}>
          <i>{i < active && <Check strokeWidth={3} />}</i>
          <span>{i === active && activeLabel ? activeLabel : s}</span>
        </li>
      ))}
    </ol>
  );
}

export function Primary({ children, busy, icon = true }: { children: ReactNode; busy?: boolean; icon?: boolean }) {
  return <span className={`w-primary${busy ? " busy" : ""}`}>{icon && <Signature strokeWidth={1.8} />}{children}</span>;
}

/** The app's token glyph (Sources/Semna/TokenCard.swift, TokenGlyph): a token body, its plug and the contacts. */
export function TokenGlyph({ className }: { className?: string }) {
  return (
    <svg viewBox="0 0 24 24" className={className} fill="none" stroke="currentColor" strokeWidth={1.3} strokeLinejoin="round" aria-hidden="true">
      <rect x="7" y="6" width="15" height="12" rx="3.5" />
      <rect x="1.5" y="8.5" width="5.5" height="7" rx="0.8" />
      <path d="M3.2 10.8h1.4M3.2 13.2h1.4" />
      <circle cx="18.3" cy="12" r="1.8" />
    </svg>
  );
}
