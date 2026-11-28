// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Semna",
    platforms: [.macOS(.v15)],
    products: [
        .executable(name: "Semna", targets: ["Semna"]),
        .executable(name: "SemnaLauncher", targets: ["SemnaLauncher"]),
        .library(name: "MockToken", type: .dynamic, targets: ["MockToken"]),
        // The command-line tool and MCP server. Named semna-cli here because SwiftPM's build folder would
        // otherwise hold both "Semna" and "semna", which collide on a case-insensitive disk. Packaging
        // (scripts/package-cli.sh) installs it as `semna`.
        .executable(name: "semna-cli", targets: ["SemnaCLI"]),
    ],
    targets: [
        .target(name: "CPKCS11", linkerSettings: [.linkedFramework("PCSC")]),
        .target(
            name: "SemnaCore",
            dependencies: ["CPKCS11"],
            swiftSettings: [.swiftLanguageMode(.v5)],
            linkerSettings: [.linkedLibrary("xml2")]
        ),
        .executableTarget(
            name: "Semna",
            dependencies: ["SemnaCore"],
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        // Login item embedded in Semna.app (Contents/Library/LoginItems/SemnaLauncher.app): opens Semna when a
        // token or card reader is plugged in. Only runs while that setting is on. See scripts/build-app.sh.
        .executableTarget(
            name: "SemnaLauncher",
            exclude: ["Info.plist"],
            swiftSettings: [.swiftLanguageMode(.v5)],
            linkerSettings: [.linkedFramework("IOKit"), .linkedFramework("AppKit")]
        ),
        // Command-line and MCP logic, kept in a library so the tests can drive it directly.
        .target(
            name: "SemnaCLIKit",
            dependencies: ["SemnaCore"],
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        .executableTarget(
            name: "SemnaCLI",
            dependencies: ["SemnaCLIKit"],
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        // Test-only PKCS#11 module with a software key. Never bundled into the app.
        .target(
            name: "MockToken",
            linkerSettings: [.linkedFramework("Security"), .linkedFramework("CoreFoundation")]
        ),
        .testTarget(
            name: "SemnaCoreTests",
            dependencies: ["SemnaCore"],
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        .testTarget(
            name: "SemnaCLITests",
            dependencies: ["SemnaCLIKit", "SemnaCore", "SemnaCLI"],
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
    ]
)
