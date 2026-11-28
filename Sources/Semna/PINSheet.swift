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
    @FocusState private var focused: Bool

    private var warning: String? {
        if hint == .finalTry || request.token.pinFinalTry { return tr("pin.final") }
        if hint == .low || request.token.pinCountLow { return tr("pin.low") }
        return nil
    }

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
            Text(tr("pin.notStored")).font(.caption).foregroundStyle(.secondary)
            HStack {
                if working {
                    if let p = model.signProgress {
                        ProgressView(value: p).frame(width: 120)
                    } else {
                        ProgressView().controlSize(.small)
                    }
                    Text(tr("sign.working")).foregroundStyle(.secondary)
                }
                Spacer()
                Button(tr("common.cancel"), role: .cancel) { dismiss() }
                    .keyboardShortcut(.cancelAction)
                    .disabled(working)
                if timestampProblem {
                    Button(tr("sign.noTimestamp")) { submit(skipTimestamp: true) }
                        .disabled(pin.isEmpty || working)
                }
                Button(timestampProblem ? tr("sign.tryAgain") : tr("common.continue")) { submit() }
                    .keyboardShortcut(.defaultAction)
                    .buttonStyle(.borderedProminent)
                    .disabled(pin.isEmpty || working)
            }
        }
        .padding(24)
        .frame(width: timestampProblem ? 520 : 420)
        .onAppear { focused = true }
        .interactiveDismissDisabled(working)
    }

    private func submit(skipTimestamp: Bool = false) {
        guard !pin.isEmpty, !working else { return }
        working = true
        error = nil
        var secret = Data(pin.utf8)
        pin = ""
        let manager = model.manager
        let ref = model.ref(request.token, request.certificate)
        let action = (skipTimestamp ? request.withoutTimestamp : nil) ?? request.action
        Task {
            let outcome: Result<Void, Error> = await Task.detached(priority: .userInitiated) {
                defer { secret.wipe() }
                return Result {
                    try manager.verifyPIN(ref, pin: secret)
                    try action(try manager.signer(for: ref, pin: secret))
                }
            }.value
            working = false
            switch outcome {
            case .success:
                dismiss()
            case .failure(SemnaError.wrongPIN(let left)):
                hint = left
                error = tr("pin.wrong")
                focused = true
            case .failure(let e):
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
        if new != confirm { return tr("pin.mismatch") }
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
            if hint == .finalTry { Notice(tone: .caution, text: tr("pin.final")) }
            if hint == .low { Notice(tone: .caution, text: tr("pin.low")) }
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
                onSuccess()
                dismiss()
            case .failure(SemnaError.wrongPIN(let left)): hint = left; error = tr("pin.wrong")
            case .failure(let e): error = e.message
            }
            await model.refresh()
        }
    }
}
