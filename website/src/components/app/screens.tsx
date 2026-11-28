import type { Dict } from "@/i18n";
import { MARK } from "../brand/geometry";
import { Check, CircleCheck, FileText, Info, MousePointer2, Search } from "lucide-react";
import { Window } from "./Window";

type UI = Dict["ui"];

function StampMark() {
  return (
    <svg viewBox="0 0 100 100" aria-hidden="true">
      <path d={MARK.ring} fill="#23287A" />
      <path className="w-ring" d={MARK.stroke} fill="none" stroke="#F8F5EF" strokeWidth={MARK.strokeWidth} strokeLinecap="round" strokeLinejoin="round" pathLength={1} />
      <circle className="w-dot" cx={MARK.dot.cx} cy={MARK.dot.cy} r={MARK.dot.r} fill="#FF7A5C" />
    </svg>
  );
}

function Toggle() {
  return <span className="w-toggle" />;
}

function Pdf({ ui, stamp = true }: { ui: UI; stamp?: boolean }) {
  return (
    <div className="w-pdf">
      <div className="l h" />
      {[92, 100, 86, 97, 72, 0, 100, 94, 88, 60].map((w, i) =>
        w ? <div key={i} className="l" style={{ width: `${w}%` }} /> : <div key={i} style={{ height: "1em" }} />,
      )}
      {stamp && (
        <div className="w-stamp">
          <StampMark />
          <small>{ui.stampTitle}</small>
          <strong>{ui.sampleName}</strong>
          <small>28.11.2026 14:32</small>
        </div>
      )}
    </div>
  );
}

export function SignPdfScreen({ ui, id }: { ui: UI; id?: string }) {
  return (
    <Window ui={ui} active="sign" title={ui.signTitle} subtitle={ui.signSubtitle} id={id}>
      <div className="w-sign-grid">
        <Pdf ui={ui} />
        <div style={{ display: "grid", gap: "1.4em" }}>
          <div className="w-card">
            <div className="w-row"><span>{ui.timestamp}</span><Toggle /></div>
            <div className="w-row"><span>{ui.visible}</span><Toggle /></div>
          </div>
          <div className="w-card">
            <div className="w-row"><span className="w-label">{ui.reason}</span><span className="w-field">{ui.reasonValue}</span></div>
            <div className="w-row"><span className="w-label">{ui.location}</span><span className="w-field">{ui.locationValue}</span></div>
          </div>
          <div style={{ display: "flex", justifyContent: "flex-end" }}>
            <span className="w-btn">{ui.signButton}</span>
          </div>
        </div>
      </div>
    </Window>
  );
}

export function StampScreen({ ui, id }: { ui: UI; id?: string }) {
  return (
    <Window ui={ui} active="sign" title={ui.signTitle} subtitle={ui.signSubtitle} id={id}>
      <div className="w-place">
        <div className="w-pdf crop">
          <div className="l h" />
          {[96, 100, 90, 98, 76, 0, 100, 93, 85, 0, 64].map((w, i) =>
            w ? <div key={i} className="l" style={{ width: `${w}%` }} /> : <div key={i} style={{ height: "1.2em" }} />,
          )}
          <div className="w-stamp big">
            <StampMark />
            <small>{ui.stampTitle}</small>
            <strong>{ui.sampleName}</strong>
            <small>{ui.reasonValue}, {ui.locationValue}</small>
          </div>
          <MousePointer2 className="w-cursor" strokeWidth={1.6} />
        </div>
        <div className="w-notice"><Info strokeWidth={2} /><span>{ui.placeHint}</span></div>
      </div>
    </Window>
  );
}

export function BatchScreen({ ui, id }: { ui: UI; id?: string }) {
  return (
    <Window ui={ui} active="sign" title={ui.signTitle} subtitle={ui.signSubtitle} id={id}>
      <div className="w-card">
        <div className="w-row" style={{ marginBottom: "0.6em" }}>
          <span className="w-strong">{ui.files}</span>
          <span className="w-chip good">5 / 5</span>
        </div>
        <div className="w-list">
          {ui.sampleFiles.map((f, i) => (
            <div key={f} className="w-file anim" style={{ animationDelay: `${0.15 + i * 0.18}s` }}>
              <FileText strokeWidth={1.8} />
              <span>{f}</span>
              <span className="ok"><Check strokeWidth={2.4} />{ui.signed}</span>
            </div>
          ))}
        </div>
      </div>
      <div className="w-notice"><CircleCheck strokeWidth={2} /><span>{ui.batchDone}</span></div>
    </Window>
  );
}

export function SignFilesScreen({ ui, id }: { ui: UI; id?: string }) {
  return (
    <Window ui={ui} active="sign" title={ui.signTitle} subtitle={ui.signSubtitle} id={id}>
      <div className="w-card">
        <div className="w-list">
          {ui.sampleOther.map((f) => (
            <div key={f} className="w-file">
              <FileText strokeWidth={1.8} />
              <span>{f}</span>
              <span className="w-chip mute">{f.endsWith("xlsx") ? "1,2 MB" : "86 KB"}</span>
            </div>
          ))}
        </div>
      </div>
      <div className="w-card">
        <div className="w-row"><span className="w-label">{ui.format}</span><span className="w-seg"><span className="on">XAdES</span><span>CAdES</span></span></div>
        <div className="w-row"><span className="w-label">{ui.packaging}</span><span className="w-seg"><span className="on">{ui.detached}</span><span>{ui.embedded}</span></span></div>
        <div className="w-row"><span>{ui.cosign}</span><span className="w-toggle" style={{ background: "#d4d3dc" }} /></div>
      </div>
      <div style={{ display: "flex", justifyContent: "flex-end" }}><span className="w-btn">{ui.signButton}</span></div>
    </Window>
  );
}

export function VerifyScreen({ ui, id }: { ui: UI; id?: string }) {
  return (
    <Window ui={ui} active="verify" title={ui.verifyTitle} subtitle={ui.verifySubtitle} id={id}>
      <div className="w-card">
        <div className="w-result">
          <span className="badge"><Check strokeWidth={2.6} /></span>
          <div>
            <h4>{ui.valid}</h4>
            <p>{ui.validBody}</p>
          </div>
        </div>
      </div>
      <div className="w-card">
        <div className="w-row"><span className="w-label">{ui.signer}</span><span className="w-strong">{ui.sampleName}</span></div>
        <div className="w-row"><span className="w-label">{ui.signedAt}</span><span>28.11.2026 14:32</span></div>
        <div className="w-row"><span className="w-label">{ui.tsLabel}</span><span className="w-chip good">{ui.tsValid}</span></div>
        <div className="w-row"><span className="w-label">{ui.format}</span><span>PAdES</span></div>
      </div>
      <div style={{ display: "flex", justifyContent: "flex-end" }}><span className="w-btn alt">{ui.exportReport}</span></div>
    </Window>
  );
}

export function WebsitesScreen({ ui, id }: { ui: UI; id?: string }) {
  const sheet = (
    <div className="w-sheet">
      <h5>{ui.approveTitle}</h5>
      <div className="warn">{ui.approveWarning}</div>
      <div className="w-row" style={{ marginTop: "1.2em" }}><span className="w-label">{ui.document}</span><span className="w-strong">{ui.sampleFiles[4]}</span></div>
      <div className="w-pin"><i /><i /><i /><i /><i /><i /><i /><i /></div>
      <div style={{ display: "flex", gap: "0.8em", justifyContent: "flex-end", marginTop: "1.4em" }}>
        <span className="w-btn alt">{ui.cancel}</span>
        <span className="w-btn">{ui.approveSign}</span>
      </div>
    </div>
  );
  return (
    <Window ui={ui} active="websites" title={ui.linkTitle} id={id} overlay={sheet}>
      <div className="w-card">
        <div className="w-row"><span className="w-strong">{ui.linkToggle}</span><Toggle /></div>
        <div className="w-row"><span className="w-label">{ui.linkOn}</span><span className="w-chip good">127.0.0.1</span></div>
      </div>
      <div className="w-card">
        <div className="w-row" style={{ marginBottom: "0.4em" }}><span className="w-strong">{ui.linkSites}</span></div>
        <div className="w-row"><span>https://msign.gov.md</span><Check strokeWidth={2.4} style={{ width: "1.1em", color: "#1e7f4f" }} /></div>
      </div>
    </Window>
  );
}

export function TokenScreen({ ui, id }: { ui: UI; id?: string }) {
  return (
    <Window ui={ui} active="token" title={ui.tokenTitle} id={id}>
      <div className="w-card">
        <div className="w-cert">
          <svg className="seal" viewBox="0 0 100 100" aria-hidden="true"><path d={MARK.ring} fill="#23287A" /><path d={MARK.stroke} fill="none" stroke="#F8F5EF" strokeWidth={MARK.strokeWidth} strokeLinecap="round" /><circle cx={MARK.dot.cx} cy={MARK.dot.cy} r={MARK.dot.r} fill="#FF7A5C" /></svg>
          <div>
            <h4>{ui.sampleName}</h4>
            <p>{ui.sampleCert}</p>
          </div>
        </div>
      </div>
      <div className="w-card">
        <div className="w-row"><span className="w-label">{ui.validUntil}</span><span><b>12.03.2027</b> <span className="w-chip good" style={{ marginLeft: "0.4em" }}>{ui.daysLeft}</span></span></div>
        <div className="w-row"><span className="w-label">{ui.usage}</span><span>{ui.usageSign}</span></div>
      </div>
      <div style={{ display: "flex", gap: "0.8em" }}>
        <span className="w-btn alt">{ui.changePIN}</span>
        <span className="w-btn alt">{ui.unblock}</span>
      </div>
      <div className="w-notice"><Info strokeWidth={2} /><span>{ui.pinNote}</span></div>
    </Window>
  );
}

export function ProtectScreen({ ui, id }: { ui: UI; id?: string }) {
  return (
    <Window ui={ui} active="protect" title={ui.protectTitle} id={id}>
      <div><span className="w-seg"><span className="on">{ui.encrypt}</span><span>{ui.decrypt}</span></span></div>
      <div className="w-card">
        <div className="w-file" style={{ padding: 0 }}><FileText strokeWidth={1.8} /><span className="w-strong">{ui.sampleOther[1]}</span><span className="w-chip mute">86 KB</span></div>
      </div>
      <div className="w-card">
        <div className="w-row"><span className="w-label">{ui.format}</span><span className="w-seg"><span className="on">{ui.password}</span><span>{ui.certificate}</span></span></div>
        <div className="w-row"><span className="w-label">{ui.password}</span><span className="w-field">••••••••••</span></div>
        <div className="w-row"><span className="w-label">{ui.confirm}</span><span className="w-field">••••••••••</span></div>
      </div>
      <div className="w-notice"><Info strokeWidth={2} /><span>{ui.noRecovery}</span></div>
      <div style={{ display: "flex", justifyContent: "flex-end" }}><span className="w-btn">{ui.encrypt}</span></div>
    </Window>
  );
}

export function HistoryScreen({ ui, id }: { ui: UI; id?: string }) {
  const rows: [string, string, "good" | "caution" | "mute", string][] = [
    [ui.sampleFiles[0], "28.11.2026", "good", ui.unchanged],
    [ui.sampleFiles[1], "27.11.2026", "good", ui.unchanged],
    [ui.sampleOther[0], "25.11.2026", "caution", ui.changed],
    [ui.sampleFiles[3], "21.11.2026", "good", ui.unchanged],
    [ui.sampleFiles[2], "14.11.2026", "mute", ui.missing],
  ];
  return (
    <Window ui={ui} active="history" title={ui.historyTitle} id={id}>
      <div style={{ display: "flex", gap: "0.8em", alignItems: "center" }}>
        <span className="w-search"><Search strokeWidth={2} />{ui.historySearch}</span>
        <span className="w-btn alt">{ui.exportCsv}</span>
      </div>
      <div className="w-card" style={{ padding: "0.8em 1.2em" }}>
        <table className="w-table">
          <thead><tr><th>{ui.colDocument}</th><th>{ui.colDate}</th><th>{ui.colFile}</th></tr></thead>
          <tbody>
            {rows.map(([d, date, tone, label]) => (
              <tr key={d}><td>{d}</td><td>{date}</td><td><span className={`w-chip ${tone}`}>{label}</span></td></tr>
            ))}
          </tbody>
        </table>
      </div>
    </Window>
  );
}

export const SCREENS = {
  "sign-pdf": StampScreen,
  batch: BatchScreen,
  "sign-files": SignFilesScreen,
  verify: VerifyScreen,
  websites: WebsitesScreen,
  token: TokenScreen,
  protect: ProtectScreen,
  history: HistoryScreen,
} as const;
export type ScreenId = keyof typeof SCREENS;
