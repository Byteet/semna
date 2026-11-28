import AppKit
import Observation
import SemnaCore
import SwiftUI

/// Website icons in memory, loaded from SiteIconCache. Icons are only ever fetched for allowed websites, and only
/// from the site itself (see SemnaCore/SiteIcons.swift). Other origins, such as blocked ones, show a cached icon if
/// there happens to be one, and the letter placeholder otherwise, so a blocked page never makes Semna contact it.
@MainActor
@Observable
final class SiteIconStore {
    static let shared = SiteIconStore()
    private(set) var images: [String: NSImage] = [:]
    private var loaded: Set<String> = []
    private var fetching: Set<String> = []
    private let cache = SiteIconCache.shared

    func image(for origin: String) -> NSImage? {
        if !loaded.contains(origin) {
            loaded.insert(origin)
            // Reading a 64 pixel PNG is quick, and it happens once per origin.
            if let data = cache.icon(for: origin), let image = NSImage(data: data) { images[origin] = image }
        }
        return images[origin]
    }

    /// Fetches the icon of an allowed website when it has none yet, or when it is older than 30 days.
    func refreshIfNeeded(_ origin: String) {
        #if DEBUG
        if ProcessInfo.processInfo.environment["SEMNA_SNAPSHOT"] != nil, ProcessInfo.processInfo.environment["SEMNA_FETCH_ICONS"] == nil { return }
        #endif
        guard !fetching.contains(origin), cache.needsRefresh(origin) else { return }
        fetching.insert(origin)
        let cache = self.cache
        Task {
            let data = await Task.detached(priority: .utility) { cache.refresh(origin) }.value
            fetching.remove(origin)
            if let data, let image = NSImage(data: data) {
                images[origin] = image
                loaded.insert(origin)
            }
        }
    }

    func forget(_ origin: String) {
        cache.remove(origin)
        images[origin] = nil
        loaded.remove(origin)
    }
}

/// A website's icon, or its first letter on the brand colour when there is none.
struct SiteIconView: View {
    let origin: String
    var size: CGFloat = 20
    @Environment(SiteIconStore.self) private var icons

    private var letter: String {
        var host = URL(string: origin)?.host ?? origin
        if host.hasPrefix("www.") { host.removeFirst(4) }
        return host.first.map { String($0).uppercased() } ?? "?"
    }

    var body: some View {
        let corner = size * 0.22
        Group {
            if let image = icons.image(for: origin) {
                Image(nsImage: image)
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(contentMode: .fit)
                    .frame(width: size, height: size)
                    .clipShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
            } else {
                Text(letter)
                    .font(.system(size: size * 0.55, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
                    .frame(width: size, height: size)
                    .background(Color.inkFill, in: RoundedRectangle(cornerRadius: corner, style: .continuous))
            }
        }
        .accessibilityHidden(true)
    }
}
