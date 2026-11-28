import CoreSpotlight
import SemnaCore
import SwiftUI
import UniformTypeIdentifiers

/// Optional Spotlight entries for signed documents, built from the local history. Off unless the person turns it on.
/// Each entry holds only what SpotlightEntry allows: file name, signing date and format.
@MainActor
final class SpotlightIndex {
    static let shared = SpotlightIndex()
    static let settingKey = "spotlightIndex"
    static let domain = "app.semna.history"

    private let index = CSSearchableIndex.default()
    /// Updates run one after another, so a quick add and remove cannot finish out of order.
    private var last: Task<Void, Never>?

    static var isEnabled: Bool { UserDefaults.standard.bool(forKey: settingKey) }

    /// Brings Spotlight in line with the history: every entry when the setting is on, nothing at all when it is off.
    func refresh(_ history: SignatureHistory) {
        let enabled = Self.isEnabled
        let entries = enabled ? SpotlightEntry.entries(from: history.records) : []
        let items = entries.map(Self.item)
        let index = self.index, previous = last
        last = Task {
            await previous?.value
            do {
                // Everything Semna indexes lives in one domain, so this empties the document index completely,
                // and replacing the whole set also drops records removed from the history. Items macOS itself
                // donates for the app's windows are in other domains and stay untouched.
                try await index.deleteSearchableItems(withDomainIdentifiers: [Self.domain])
                if !items.isEmpty { try await index.indexSearchableItems(items) }
            } catch {
                #if DEBUG
                fputs("spotlight: \(error)\n", stderr)
                #endif
            }
        }
    }

    private static func item(_ entry: SpotlightEntry) -> CSSearchableItem {
        let attributes = CSSearchableItemAttributeSet(contentType: .content)
        attributes.title = entry.fileName
        attributes.displayName = entry.fileName
        attributes.contentDescription = tr("spotlight.description", Formatters.date(entry.date, time: true), entry.format)
        attributes.contentCreationDate = entry.date
        let item = CSSearchableItem(uniqueIdentifier: entry.id.uuidString, domainIdentifier: domain, attributeSet: attributes)
        // Spotlight forgets items after a month unless told otherwise. These stay until the history changes.
        item.expirationDate = .distantFuture
        return item
    }

    #if DEBUG
    /// Development aid: prints what Spotlight holds for Semna once pending updates are done, then quits.
    /// mdfind cannot see app entries, so this is the way to check them without clicking through Spotlight.
    func printIndexedAndExit() {
        let previous = last
        Task {
            await previous?.value
            try? await Task.sleep(for: .seconds(2))
            let context = CSSearchQueryContext()
            context.fetchAttributes = ["title", "contentDescription", "contentCreationDate"]
            let query = CSSearchQuery(queryString: "title == \"*\"cd", queryContext: context)
            var lines: [String] = []
            query.foundItemsHandler = { items in
                lines += items.map { "\($0.domainIdentifier ?? "-") \($0.uniqueIdentifier) title=\($0.attributeSet.title ?? "") description=\($0.attributeSet.contentDescription ?? "")" }
            }
            query.completionHandler = { error in
                fputs("spotlight: \(lines.count) entries\(error.map { " (\($0))" } ?? "")\n" + lines.sorted().map { $0 + "\n" }.joined(), stderr)
                exit(0)
            }
            query.start()
        }
    }
    #endif

    /// Opens the History record behind a Spotlight result. Returns false for anything else.
    @discardableResult
    static func open(_ activity: NSUserActivity) -> Bool {
        guard activity.activityType == CSSearchableItemActionType,
              let id = (activity.userInfo?[CSSearchableItemActivityIdentifier] as? String).flatMap(UUID.init) else { return false }
        SystemRouter.showHistory(entry: id)
        return true
    }
}

/// The switch in Settings. Turning it off deletes every Semna entry from Spotlight.
struct SpotlightSetting: View {
    @Environment(AppModel.self) private var model
    @AppStorage(SpotlightIndex.settingKey) private var enabled = false
    var body: some View {
        Toggle(isOn: $enabled) {
            Text(tr("settings.spotlight"))
            Text(tr("settings.spotlight.hint"))
        }
        .onChange(of: enabled) { SpotlightIndex.shared.refresh(model.history) }
    }
}
