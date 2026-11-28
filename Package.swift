// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Semna",
    platforms: [.macOS(.v26)],
    products: [
        .executable(name: "Semna", targets: ["Semna"]),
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
