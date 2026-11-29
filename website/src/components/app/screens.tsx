import type { Dict } from "@/i18n";
import { ArrowDownUp, Check, ChevronRight, FileSpreadsheet, FileText, FingerprintPattern, KeyRound, LockOpen, MousePointer2, Search, X } from "lucide-react";
import { ALTITA, MOTIFS } from "../brand/geometry";
import { Stitches } from "../brand/Stitches";
import { IRow, ISection, ISeg, ISteps, IToggle, Primary, TokenGlyph, Window } from "./Window";

type UI = Dict["ui"];

/** The altiță turned on its side, for the vertical band at the left edge of the token card. */
function strip(rows: number) {
  const cols = ALTITA[0].length;
  return Array.from({ length: Math.min(rows, cols) }, (_, i) => ALTITA.map((r) => r[i]).join(""));
}

/** A PDF page: grey text lines, and the neutral stamp the app draws (facts only, no logo). */
function Page({ ui, stamp = true, lines = [92, 100, 86, 97, 72, 0, 100, 94, 88, 60], small, cursor }: {
  ui: UI; stamp?: boolean; lines?: number[]; small?: boolean; cursor?: boolean;
}) {
  return (
    <div className={`w-page${small ? " small" : ""}`}>
      <div className="l h" />
      {lines.map((w, i) => (w ? <div key={i} className="l" style={{ width: `${w}%` }} /> : <div key={i} className="gap" />))}
      {stamp && (
        <div className="w-stamp">
          <small>{ui.stampTitle}</small>
          <strong>{ui.sampleName}</strong>
          <small>28.11.2026 20:53</small>
        </div>
      )}
      {cursor && <MousePointer2 className="w-cursor" strokeWidth={1.6} />}
    </div>
  );
}

/** A document laid on the cloth, as a card: its thumbnail, name, type and size, and what will happen to it. */
function FileCard({ name, kind, size, note, icon: Icon = FileText }: { name: string; kind: string; size: string; note: string; icon?: typeof FileText }) {
  return (
    <div className="w-file-card">
      <span className="thumb"><Icon strokeWidth={1.4} /></span>
      <div>
        <b>{name}</b>
        <span className="meta"><span className="w-chip mute">{kind}</span>{size}</span>
        <small>{note}</small>
      </div>
      <X className="x" strokeWidth={2} />
    </div>
  );
}

/** The inspector's certificate: a small charcoal token card with the altiță at its edge. */
function MiniCard({ ui }: { ui: UI }) {
  return (
    <div className="i-mini">
      <Stitches grid={strip(14)} className="i-mini-strip" />
      <div>
        <b>{ui.sampleName}</b>
        <span className="row"><small>{ui.validUntil} {ui.validDate}</small><span className="left">{ui.daysLeft}</span></span>
      </div>
    </div>
  );
}

function HeadActions({ ui }: { ui: UI }) {
  return <div className="win-actions"><span className="w-secondary small">{ui.clear}</span><span className="w-secondary small">+ {ui.addFiles}</span></div>;
}

const STEP_KEYS = ["stepConnecting", "stepPin", "stepSigning", "stepTimestamp", "stepSaving"] as const;

function PdfInspector({ ui }: { ui: UI }) {
  return (
    <>
      <ISection title={ui.certificate}><MiniCard ui={ui} /></ISection>
      <ISection title={ui.format}><ISeg full options={["PAdES", "XAdES", "CAdES"]} /></ISection>
      <ISection title={ui.timeSection}>
        <IToggle label={ui.timestamp} />
        <IToggle label={ui.longTerm} />
      </ISection>
      <ISection title={ui.stampSection}>
        <IToggle label={ui.visible} />
        <IRow label={ui.reason} value={<span className="w-field">{ui.reasonValue}</span>} />
      </ISection>
    </>
  );
}

/** Hero: one PDF on the cloth, its card beside it, the options in the inspector and the red Sign button. */
export function SignPdfScreen({ ui, id }: { ui: UI; id?: string }) {
  return (
    <Window ui={ui} mode="sign" title={ui.signTitle} subtitle={ui.signSubtitle} id={id} actions={<HeadActions ui={ui} />}
      inspector={<PdfInspector ui={ui} />} footer={<Primary>{ui.signButton}</Primary>}>
      <div className="w-signgrid">
        <Page ui={ui} />
        <FileCard name={ui.sampleFiles[0]} kind="PDF" size="66 KB" note={ui.stampPage} />
      </div>
    </Window>
  );
}

/** Sign PDF: placing the stamp on the page, while the signing steps run in the inspector. */
export function StampScreen({ ui, id }: { ui: UI; id?: string }) {
  return (
    <Window ui={ui} mode="sign" title={ui.signTitle} subtitle={ui.signSubtitle} id={id}
      inspector={
        <>
          <ISection title={ui.certificate}><MiniCard ui={ui} /></ISection>
          <ISection title={ui.steps}><ISteps items={STEP_KEYS.map((k) => ui[k])} active={2} activeLabel={ui.stepSigningActive} /></ISection>
        </>
      }
      footer={<Primary busy>{ui.working}</Primary>}>
      <div className="w-signgrid">
        <Page ui={ui} lines={[96, 100, 90, 98, 76, 0, 100, 93, 85, 0, 64]} cursor />
        <div className="w-col">
          <FileCard name={ui.sampleFiles[0]} kind="PDF" size="66 KB" note={ui.stampPage} />
          <p className="w-hint">{ui.placeHint}</p>
        </div>
      </div>
    </Window>
  );
}

export function BatchScreen({ ui, id }: { ui: UI; id?: string }) {
  return (
    <Window ui={ui} mode="sign" title={ui.signTitle} subtitle={ui.batchSubtitle} id={id} actions={<HeadActions ui={ui} />}
      inspector={
        <>
          <ISection title={ui.certificate}><MiniCard ui={ui} /></ISection>
          <ISection title={ui.format}><ISeg full options={[ui.batchEach, ui.batchOne]} /></ISection>
          <ISection title={ui.copies}><IRow label={ui.folder} value={<span className="w-field">{ui.copiesValue}</span>} /></ISection>
          <ISection title={ui.timeSection}><IToggle label={ui.timestamp} /></ISection>
        </>
      }
      footer={<Primary>{ui.batchButton}</Primary>}>
      <div className="w-cards">
        {ui.sampleFiles.map((f, i) => (
          <FileCard key={f} name={f} kind="PDF" size={["51 KB", "60 KB", "66 KB", "48 KB", "39 KB"][i]} note={ui.stampPage} />
        ))}
      </div>
    </Window>
  );
}

export function SignFilesScreen({ ui, id }: { ui: UI; id?: string }) {
  return (
    <Window ui={ui} mode="sign" title={ui.signTitle} subtitle={ui.filesSubtitle} id={id} actions={<HeadActions ui={ui} />}
      inspector={
        <>
          <ISection title={ui.certificate}><MiniCard ui={ui} /></ISection>
          <ISection title={ui.format}><ISeg full options={["XAdES", "CAdES"]} /></ISection>
          <ISection title={ui.packaging}><ISeg full options={[ui.detached, ui.embedded]} /></ISection>
          <ISection title={ui.steps}><ISteps items={STEP_KEYS.map((k) => ui[k])} active={2} activeLabel={ui.stepSigningActive} /></ISection>
        </>
      }
      footer={<Primary>{ui.signButton}</Primary>}>
      <div className="w-cards">
        <FileCard name={ui.sampleOther[0]} kind="XLSX" size="1,2 MB" note={ui.together} icon={FileSpreadsheet} />
        <FileCard name={ui.sampleOther[1]} kind="DOCX" size="86 KB" note={ui.together} />
      </div>
    </Window>
  );
}

/** Verify: the result as a certificate of verification, with each signature on a timeline. */
export function VerifyScreen({ ui, id }: { ui: UI; id?: string }) {
  const sigs = [ui.signedOn1, ui.signedOn2];
  return (
    <Window ui={ui} mode="verify" title={ui.verifyTitle} subtitle={ui.verifySubtitle} id={id}
      inspector={
        <>
          <ISection title={ui.selected}><div className="i-state"><i className="dot" />{ui.validSig}</div></ISection>
          <ISection title={ui.details}>
            <IRow label={ui.signer} value={<b>{ui.sampleName}</b>} />
            <IRow label={ui.certificate} value={ui.org} />
            <IRow label={ui.format} value="PAdES" />
            <IRow label={ui.tsLabel} value={<span className="w-chip good icon"><Check strokeWidth={2.6} /></span>} />
          </ISection>
        </>
      }
      footer={<Primary icon={false}>{ui.exportReport}</Primary>}>
      <div className="w-certificate">
        <div className="w-cert-file"><FileText strokeWidth={1.4} /><span>{ui.checkedLine}</span></div>
        <div className="w-cert-head">
          <span className="badge"><Check strokeWidth={2.8} /></span>
          <div>
            <h4>{ui.allValid}</h4>
            <p>{ui.validBody}</p>
          </div>
        </div>
        <div className="w-cert-count">{ui.signatureCount}</div>
        <ol className="w-timeline">
          {sigs.map((when, i) => (
            <li key={when} className={i === 0 ? "on" : undefined}>
              <i><Check strokeWidth={3} /></i>
              <div>
                <b>{ui.sampleName}</b>
                <span className="chips"><span className="w-chip mute">PAdES</span><span className="w-chip good">{ui.validSig}</span></span>
                <span>{when}</span>
              </div>
            </li>
          ))}
        </ol>
      </div>
    </Window>
  );
}

/** Websites: the allowed sites as tiles (generic monograms here, the app shows each site's own icon), and the activity. */
export function WebsitesScreen({ ui, id }: { ui: UI; id?: string }) {
  const sites = ["msign.gov.md", "mpass.gov.md", "e-factura.sfs.md", "business.maib.md"];
  const activity = [
    { time: "20:37", site: sites[0], what: ui.outcomeAccepted, tone: "good" },
    { time: "19:14", site: sites[3], what: ui.outcomeDelivered, tone: "good" },
    { time: "16:30", site: sites[2], what: ui.outcomeCancelled, tone: "mute" },
  ];
  return (
    <Window ui={ui} mode="websites" title={ui.linkTitle} subtitle={ui.linkSubtitle} id={id}
      inspector={
        <>
          <ISection title={ui.websiteLink}>
            <IToggle label={ui.linkToggle} />
            <div className="i-state"><i className="dot" />{ui.linkOn}</div>
          </ISection>
          <ISection title={ui.stampSection}><IToggle label={ui.webstamp} on={false} /></ISection>
          <ISection><p className="i-note">{ui.iconsNote}</p></ISection>
        </>
      }>
      <div className="w-subhead"><b>{ui.allowed}</b><span>{ui.allowedCount}</span></div>
      <div className="w-tiles">
        {sites.map((s, i) => (
          <div key={s} className="w-tile">
            <span className={`fav f${i}`}>{s[0].toUpperCase()}</span>
            <b>{s}</b>
            {i < 2 && <small>{ui.canRead}</small>}
          </div>
        ))}
      </div>
      <div className="w-subhead"><b>{ui.activity}</b></div>
      <ol className="w-activity">
        {activity.map((a) => (
          <li key={a.time}><time>{a.time}</time><i className={a.tone} /><b>{a.site}</b><span>{a.what}</span></li>
        ))}
      </ol>
    </Window>
  );
}

/**
 * The token panel, opened from the chip: the token card (charcoal cloth, the altiță down its left edge, the holder,
 * the validity sewn as a line of gold stitches), PIN and PUK as a list, and the certificate. It floats as glass over
 * the Sign screen's empty cloth.
 */
const VALID_STITCHES = 36;
function validityLine(daysLeft: number, total = 1096) {
  const sewn = Math.max(1, Math.round((daysLeft / total) * VALID_STITCHES));
  return [(daysLeft < 30 ? "R" : "G").repeat(sewn) + "F".repeat(VALID_STITCHES - sewn)];
}

export function TokenScreen({ ui, id }: { ui: UI; id?: string }) {
  const panel = (
    <div className="w-panel glass">
      <div className="w-panel-head"><span className="win-romb" /><b>{ui.tokenTitle}</b></div>
      <div className="w-tcard">
        <Stitches grid={strip(30)} className="w-tcard-strip" />
        <div className="w-tcard-body">
          <div className="w-tcard-top">
            <span className="w-tcard-model"><TokenGlyph /><span>MK1<small><i className="dot" />{ui.connected}</small></span></span>
            <span className="w-tcard-issuer">Semna Test Root</span>
          </div>
          <h4>{ui.sampleName}</h4>
          <p>{ui.org}</p>
          <div className="w-tcard-valid">
            <span>{ui.validUntil}<b>{ui.validDate}</b></span>
            <span className="w-tcard-left">{ui.daysLeft}</span>
          </div>
          <Stitches grid={validityLine(801)} className="w-tcard-line" colours={{ G: "#D9AE4A", R: "#E86E74", F: "rgba(243, 238, 228, 0.16)" }} />
        </div>
      </div>
      <div className="i-title">{ui.pinPuk}</div>
      <ul className="w-list">
        <li><KeyRound strokeWidth={1.7} /><span>{ui.changePIN}</span><ChevronRight className="chev" strokeWidth={2} /></li>
        <li><LockOpen strokeWidth={1.7} /><span>{ui.unblock}</span><ChevronRight className="chev" strokeWidth={2} /></li>
        <li><KeyRound strokeWidth={1.7} /><span>{ui.changePUK}</span><ChevronRight className="chev" strokeWidth={2} /></li>
        <li><FingerprintPattern strokeWidth={1.7} /><span>{ui.pinSaved}<small>{ui.pinSavedHint}</small></span></li>
      </ul>
      <div className="i-title">{ui.certificates}</div>
      <ul className="w-list">
        <li><TokenGlyph /><span>{ui.sampleName}<small>{ui.certUsage}</small></span><ChevronRight className="chev" strokeWidth={2} /></li>
      </ul>
    </div>
  );
  return (
    <Window ui={ui} mode="sign" title={ui.signTitle} subtitle={ui.signSubtitle} id={id} chipOpen overlay={panel}>
      <div className="w-cloth">
        <Stitches grid={MOTIFS.romb} className="w-cloth-romb" />
        <h5>{ui.dropTitle}</h5>
        <p>{ui.dropBody}</p>
        <span className="w-secondary small">{ui.chooseFiles}</span>
      </div>
    </Window>
  );
}

export function ProtectScreen({ ui, id }: { ui: UI; id?: string }) {
  return (
    <Window ui={ui} mode={null} title={ui.protectTitle} subtitle={ui.protectSubtitle} id={id}
      actions={<ISeg options={[ui.encrypt, ui.decrypt]} />}
      inspector={
        <>
          <ISection title={ui.method}><ISeg full options={[ui.password, ui.certificateOption]} /></ISection>
          <ISection title={ui.password}>
            <span className="w-field wide">••••••••••</span>
            <span className="w-field wide">••••••••••</span>
            <p className="i-note">{ui.noRecovery}</p>
          </ISection>
        </>
      }
      footer={<Primary icon={false}>{ui.encrypt}</Primary>}>
      <div className="w-cards">
        <FileCard name={ui.sampleOther[1]} kind="DOCX" size="86 KB" note={ui.protectSubtitle} />
      </div>
    </Window>
  );
}

export function HistoryScreen({ ui, id }: { ui: UI; id?: string }) {
  const rows: [string, string, string, "good" | "caution" | "mute", string][] = [
    [ui.sampleFiles[0], "PAdES", "28.11.2026", "good", ui.unchanged],
    [ui.sampleOther[1], "XAdES-BES", "28.11.2026", "good", ui.unchanged],
    [ui.sampleFiles[1], "PAdES", "27.11.2026", "good", ui.unchanged],
    [ui.sampleOther[0], "CAdES", "25.11.2026", "caution", ui.changed],
    [ui.sampleFiles[3], "PAdES", "21.11.2026", "good", ui.unchanged],
    [ui.sampleFiles[2], "PAdES", "14.11.2026", "mute", ui.missing],
  ];
  return (
    <Window ui={ui} mode="history" title={ui.historyTitle} subtitle={ui.historySubtitle} id={id}
      actions={<span className="w-search"><Search strokeWidth={2} />{ui.historySearch}</span>}
      inspector={
        <ISection title={ui.selected}>
          <IRow label={ui.total} value="128" />
          <IRow label={ui.changedSince} value="1" />
          <IRow label={ui.forSites} value="37" />
        </ISection>
      }
      footer={<Primary icon={false}>{ui.exportCsv}</Primary>}>
      <div className="w-table-wrap">
        <table className="w-table">
          <thead>
            <tr>
              <th>{ui.colDocument}</th>
              <th>{ui.colSigner}</th>
              <th>{ui.colFormat}</th>
              <th className="sorted">{ui.colDate}<ArrowDownUp strokeWidth={2} /></th>
              <th>{ui.colFile}</th>
            </tr>
          </thead>
          <tbody>
            {rows.map(([d, fmt, date, tone, label], i) => (
              <tr key={d} className={i === 0 ? "sel" : undefined}>
                <td>{d}</td><td>{ui.sampleName}</td><td>{fmt}</td><td>{date}</td><td><span className={`w-chip ${tone}`}>{label}</span></td>
              </tr>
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
