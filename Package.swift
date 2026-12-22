// swift-tools-version:6.4

import PackageDescription

// What Xcode 27 gives a new app, in Swift 6 mode (brandbook, Toolchain and
// SDK): everything is @MainActor unless it says otherwise, the two settings
// behind approachable concurrency, and imports each file names itself. What
// runs off the main actor says so with `nonisolated` or `@concurrent`.
let houseSettings: [SwiftSetting] = [
    .swiftLanguageMode(.v6),
    .defaultIsolation(MainActor.self),
    .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
    .enableUpcomingFeature("InferIsolatedConformances"),
    .enableUpcomingFeature("MemberImportVisibility"),
]

let package = Package(
    name: "MenuBarFolders",
    // The app requires macOS 27.3, as every Imperator app does, on Apple silicon only.
    // The SDK stamp that decides which generation of AppKit controls gets drawn is
    // applied by the Makefile through -Xlinker -platform_version.
    platforms: [.macOS("27.3")],
    targets: [
        .executableTarget(
            name: "MenuBarFolders",
            path: "Sources/MenuBarFolders",
            swiftSettings: houseSettings
        ),
        .testTarget(
            name: "MenuBarFoldersTests",
            dependencies: ["MenuBarFolders"],
            path: "Tests/MenuBarFoldersTests",
            swiftSettings: houseSettings
        ),
    ]
)
