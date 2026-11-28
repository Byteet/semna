import AppIntents

/// Ready-made shortcuts that appear in Shortcuts and Spotlight as soon as Semna is installed. The phrases are
/// translated in Resources/Localization/<lang>.lproj/AppShortcuts.strings.
struct SemnaShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: SignWithSemnaIntent(),
            phrases: ["Sign with \(.applicationName)", "Sign a document with \(.applicationName)"],
            shortTitle: "Sign with Semna",
            systemImageName: "signature"
        )
        AppShortcut(
            intent: VerifySignaturesIntent(),
            phrases: ["Verify signatures with \(.applicationName)", "Check a signature with \(.applicationName)"],
            shortTitle: "Verify signatures",
            systemImageName: "checkmark.seal"
        )
        AppShortcut(
            intent: OpenHistoryIntent(),
            phrases: ["Open signing history in \(.applicationName)", "Show \(.applicationName) history"],
            shortTitle: "Signing history",
            systemImageName: "clock.arrow.circlepath"
        )
    }

    static let shortcutTileColor: ShortcutTileColor = .navy
}
