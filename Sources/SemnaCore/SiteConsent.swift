import Foundation

/// Which websites may read your certificate. A site being on the list only lets it talk to Semna. The first time it
/// asks for your certificate, which holds your name and any ID number, you decide, once for each site.
public actor SiteConsent {
    public typealias Ask = @Sendable (String) async -> Bool
    public typealias Save = @Sendable ([String]) -> Void

    private var granted: Set<String>
    private var asking: [String: Task<Bool, Never>] = [:]
    private var declined: [String: Date] = [:]
    private let ask: Ask
    private let save: Save
    /// A page may ask repeatedly, so a "no" stands for a while instead of bringing the question straight back.
    private let quiet: TimeInterval

    public init(granted: [String], quiet: TimeInterval = 60, ask: @escaping Ask, save: @escaping Save) {
        self.granted = Set(granted); self.quiet = quiet; self.ask = ask; self.save = save
    }

    public func check(_ origin: String) async -> Bool {
        if granted.contains(origin) { return true }
        if let when = declined[origin], Date().timeIntervalSince(when) < quiet { return false }
        // A page often makes several calls at once, and they share one question.
        if let running = asking[origin] { return await running.value }
        let ask = self.ask
        let task = Task { await ask(origin) }
        asking[origin] = task
        let answer = await task.value
        asking[origin] = nil
        if answer {
            granted.insert(origin)
            declined[origin] = nil
            save(granted.sorted())
        } else {
            declined[origin] = Date()
        }
        return answer
    }

    public func revoke(_ origin: String) {
        declined[origin] = nil
        if granted.remove(origin) != nil { save(granted.sorted()) }
    }
}
