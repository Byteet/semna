// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Semna",
    platforms: [.macOS(.v15)],
    products: [
        .executable(name: "Semna", targets: ["Semna"]),
        .executable(name: "SemnaLauncher", targets: ["SemnaLauncher"]),
        .library(name: "MockToken", type: .dynamic, targets: ["MockToken"]),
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
    ]
)
