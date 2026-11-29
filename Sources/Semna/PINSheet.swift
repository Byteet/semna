import SemnaCore
import SwiftUI

/// Collects the PIN, proves it against the token, then runs the pending work off the main thread.
struct PINSheet: View {
    let request: PINRequest
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var pin = ""
    @State private var error: String?
    @State private var working = false
    @State private var hint: AttemptsHint = .unknown
    @State private var timestampProblem = false
    /// The token said the PIN is locked, so the attempts warnings (from the token as it was when the sheet opened) no longer apply.
    @State private var locked = false
    /// Off unless the person ticks it, every time the sheet opens.
    @State private var remember = false
    @State private var hasSaved = false
    @State private var offeredSaved = false
    @FocusState private var focused: Bool

    private var warning: String? {
        if locked { return nil }
        if hint == .finalTry || request.token.pinFinalTry { return tr("pin.final") }
        if hint == .low || request.token.pinCountLow { return tr("pin.low") }
        return nil
    }
    /// A retry (for example without a timestamp) can use the typed PIN or the saved one.
    private var canSubmit: Bool { !working && (!pin.isEmpty || hasSaved) }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 12) {
                SemnaMark(size: 38)
                VStack(alignment: .leading, spacing: 2) {
                    Text(tr("pin.title")).font(.system(size: 20, weight: .medium, design: .serif))
                    Text(request.certificate.certificate.displayName).foregroundStyle(.secondary).lineLimit(1)
                }
            }
            SecureField(tr("pin.placeholder"), text: $pin)
                .textFieldStyle(.roundedBorder)
                .controlSize(.large)
                .focused($focused)
                .disabled(working)
                .onSubmit { submit() }
            if let warning { Notice(tone: .caution, text: warning) }
            if let error { Notice(tone: .danger, text: error) }
            if timestampProblem { Text(tr("sign.tsFailed")).font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true) }
            if hasSaved {
                HStack(alignment: .firstTextBaseline) {
                    Text(tr("pin.saved.ready")).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 8)
                    SavedPINButton { submitSaved() }.disabled(working)
                }
            } else if SavedPIN.canRemember(request.token) {
                RememberPINToggle(isOn: $remember).disabled(working)
            } else {
                Text(tr("pin.notStored")).font(.caption).foregroundStyle(.secondary)
            }
            HStack {
                if working {
                    SigningStepLabel(step: model.signStep, file: model.signFile, progress: model.signProgress)
                }
                Spacer()
                Button(tr("common.cancel"), role: .cancel) { dismiss() }
                    .keyboardShortcut(.cancelAction)
                    .disabled(working)
                if timestampProblem {
                    Button(tr("sign.noTimestamp")) { submit(skipTimestamp: true) }
                        .disabled(!canSubmit)
                }
                Button(timestampProblem ? tr("sign.tryAgain") : tr("common.continue")) { submit() }
                    .keyboardShortcut(.defaultAction)
                    .buttonStyle(.borderedProminent)
                    .disabled(timestampProblem ? !canSubmit : (pin.isEmpty || working))
            }
        }
        .padding(24)
        .frame(width: timestampProblem ? 520 : 440)
        .onAppear {
            focused = true
            #if DEBUG
            if let auto = ProcessInfo.processInfo.environment["SEMNA_AUTOPIN"] {
                pin = auto
                DispatchQueue.main.async { submit() }
                return
            }
            #endif
            hasSaved = SavedPIN.isSaved(request.token, request.certificate)
            // Offered once when the sheet opens. Cancelling Touch ID leaves the PIN field ready.
            if hasSaved, !offeredSaved {
                offeredSaved = true
                submitSaved()
            }
        }
        .interactiveDismissDisabled(working)
    }

    /// Typed PIN when there is one, otherwise the saved PIN.
    private func submit(skipTimestamp: Bool = false) {
        guard !working else { return }
        if pin.isEmpty {
            if hasSaved { submitSaved(skipTimestamp: skipTimestamp) }
            return
        }
        let secret = Data(pin.utf8)
        pin = ""
        run(secret, saved: false, skipTimestamp: skipTimestamp)
    }

    private func submitSaved(skipTimestamp: Bool = false) {
        guard !working else { return }
        working = true
        Task {
            let secret = await SavedPIN.load(request.token, request.certificate)
            working = false
            if let secret { run(secret, saved: true, skipTimestamp: skipTimestamp) } else { focused = true }
        }
    }

    private func run(_ pinData: Data, saved: Bool, skipTimestamp: Bool) {
        var secret = pinData
        working = true
        error = nil
        model.clearSigningStatus()
        let manager = model.manager
        let ref = model.ref(request.token, request.certificate)
        let action = (skipTimestamp ? request.withoutTimestamp : nil) ?? request.action
        let report = model.stepReporter()
        let keep = remember && !saved, token = request.token, certificate = request.certificate
        Task {
            // savedOK: nil when nothing was to be saved or the PIN never got that far.
            let outcome: (Result<Void, Error>, savedOK: Bool?) = await Task.detached(priority: .userInitiated) {
                defer { secret.wipe() }
                var savedOK: Bool?
                let result = Result {
                    try manager.verifyPIN(ref, pin: secret, progress: report)
                    // Saved only once the token has accepted it, so a mistyped PIN is never remembered.
                    if keep { savedOK = SavedPIN.save(secret, token: token, certificate: certificate) }
                    try action(try manager.signer(for: ref, pin: secret))
                }
                return (result, savedOK)
            }.value
            working = false
            model.clearSigningStatus()
            if outcome.savedOK == true { hasSaved = true; remember = false }
            switch outcome.0 {
            case .success:
                dismiss()
                // The signature is done either way. The person asked for the PIN to be kept, so say it was not.
                if outcome.savedOK == false {
                    DispatchQueue.main.async {
                        let alert = NSAlert()
                        alert.messageText = tr("pin.saveFailed")
                        alert.runModal()
                    }
                }
            case .failure(let e) where saved && SavedPIN.refusesPIN(e):
                // Never tried again: the token counts every wrong attempt.
                SavedPIN.store.delete(SavedPIN.key(token, certificate))
                hasSaved = false
                if case SemnaError.wrongPIN(let left) = e { hint = left }
                if case SemnaError.pinLocked = e { locked = true; error = e.message } else { error = tr("pin.savedWrong") }
                focused = true
            case .failure(SemnaError.wrongPIN(let left)):
                hint = left
                error = tr("pin.wrong")
                focused = true
            case .failure(let e):
                // "Last attempt" no longer applies once the PIN is locked.
                if case SemnaError.pinLocked = e { hint = .unknown; locked = true }
                if case SemnaError.timestampFailed = e, request.withoutTimestamp != nil {
                    timestampProblem = true
                    focused = true
                }
                error = e.message
            }
            await model.refresh()
        }
    }
}

struct PINChangeSheet: View {
    enum Mode { case change, unblock, changePUK }
    let mode: Mode
    let token: TokenSnapshot
    var onSuccess: () -> Void = {}
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var current = ""
    @State private var new = ""
    @State private var confirm = ""
    @State private var error: String?
    @State private var working = false
    @State private var hint: AttemptsHint = .unknown

    private var problem: String? {
        guard !new.isEmpty, !confirm.isEmpty else { return nil }
        if new != confirm { return (mode == .changePUK ? tr("puk.mismatch") : tr("pin.mismatch")) }
        // Only limits the token really reported. The token itself makes the final decision.
        if token.minPin > 0, token.maxPin > 0, new.count < token.minPin || new.count > token.maxPin { return tr("pin.length", token.minPin, token.maxPin) }
        return nil
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(mode == .change ? tr("token.changePIN") : (mode == .unblock ? tr("token.unblock") : tr("token.changePUK")))
                .font(.system(size: 20, weight: .medium, design: .serif))
            Form {
                SecureField(mode == .change ? tr("pin.current") : (mode == .unblock ? tr("pin.puk") : tr("puk.current")), text: $current)
                SecureField(mode == .changePUK ? tr("puk.new") : tr("pin.new"), text: $new)
                SecureField(mode == .changePUK ? tr("puk.confirm") : tr("pin.confirm"), text: $confirm)
            }
            .formStyle(.columns)
            .disabled(working)
            Text(mode == .changePUK ? tr("puk.rule") : tr("pin.rule")).font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            // Unblocking and changing the PUK check the PUK, so its attempts are the ones running out.
            if hint == .finalTry { Notice(tone: .caution, text: (mode == .change ? tr("pin.final") : tr("puk.final"))) }
            if hint == .low { Notice(tone: .caution, text: (mode == .change ? tr("pin.low") : tr("puk.low"))) }
            if let problem { Notice(tone: .caution, text: problem) }
            if let error { Notice(tone: .danger, text: error) }
            HStack {
                if working { ProgressView().controlSize(.small) }
                Spacer()
                Button(tr("common.cancel"), role: .cancel) { dismiss() }.keyboardShortcut(.cancelAction).disabled(working)
                Button(tr("common.continue"), action: submit)
                    .keyboardShortcut(.defaultAction)
                    .buttonStyle(.borderedProminent)
                    .disabled(current.isEmpty || new.isEmpty || confirm.isEmpty || problem != nil || working)
            }
        }
        .padding(24)
        .frame(width: 440)
    }

    private func submit() {
        working = true
        error = nil
        var old = Data(current.utf8), fresh = Data(new.utf8)
        current = ""; new = ""; confirm = ""
        let manager = model.manager, t = token, m = mode
        Task {
            let outcome: Result<Void, Error> = await Task.detached {
                defer { old.wipe(); fresh.wipe() }
                return Result {
                    switch m {
                    case .change: try manager.changePIN(driver: t.driver, slot: t.slot, old: old, new: fresh)
                    case .unblock: try manager.resetPIN(driver: t.driver, slot: t.slot, puk: old, new: fresh)
                    case .changePUK: try manager.changePUK(driver: t.driver, slot: t.slot, old: old, new: fresh)
                    }
                }
            }.value
            working = false
            switch outcome {
            case .success:
                // A remembered PIN (or PUK change aftermath) no longer matches the token, so it goes.
                if m != .changePUK { SavedPIN.store.delete(serial: t.serial) }
                onSuccess()
                dismiss()
            case .failure(SemnaError.wrongPIN(let left)): hint = left; error = (m == .change ? tr("pin.wrong") : tr("puk.wrong"))
            case .failure(let e): hint = .unknown; error = e.message
            }
            await model.refresh()
        }
    }
}
