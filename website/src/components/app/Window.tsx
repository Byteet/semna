import type { ReactNode } from "react";
import type { Dict } from "@/i18n";
import { Globe, History, KeyRound, Lock, PenLine, ShieldCheck, Trash2 } from "lucide-react";

export type NavKey = keyof Dict["ui"]["nav"];
const NAV: { key: NavKey; Icon: typeof Globe }[] = [
  { key: "token", Icon: KeyRound },
  { key: "sign", Icon: PenLine },
  { key: "verify", Icon: ShieldCheck },
  { key: "websites", Icon: Globe },
  { key: "history", Icon: History },
  { key: "protect", Icon: Lock },
  { key: "shred", Icon: Trash2 },
];

/**
 * A stylized Semna window (not a screenshot). Sized in em off the container width, so it scales
 * as one picture from phone to desktop. Decorative: the feature text next to it carries the meaning.
 */
export function Window({ ui, active, title, subtitle, children, overlay, id }: {
  ui: Dict["ui"];
  active: NavKey;
  title: string;
  subtitle?: string;
  children: ReactNode;
  overlay?: ReactNode;
  id?: string;
}) {
  return (
    <div className="win-wrap" data-shot={id}>
      <div className="win" aria-hidden="true">
        <aside className="win-side">
          <div className="win-lights"><i /><i /><i /></div>
          {NAV.map(({ key, Icon }) => (
            <div key={key} className={`win-nav${key === active ? " on" : ""}`}>
              <Icon strokeWidth={1.8} />
              <span>{ui.nav[key]}</span>
            </div>
          ))}
          <div className="win-status">
            <b>{ui.connected}</b>
            <span>{ui.native}</span>
          </div>
        </aside>
        <div className={`win-main${overlay ? " w-dim" : ""}`}>
          <div className="win-title">{title}</div>
          {subtitle && <div className="win-sub">{subtitle}</div>}
          <div className="win-body">{children}</div>
        </div>
        {overlay}
      </div>
    </div>
  );
}
