// swift-tools-version:6.4

import PackageDescription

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
            // The Xcode 27 template defaults: everything is @MainActor unless it says
            // otherwise, and the compiler rejects data races rather than warning. What
            // runs off the main actor says so with `nonisolated`, and each one is there
            // because a detached task calls it.
            swiftSettings: [
                .swiftLanguageMode(.v6),
                .defaultIsolation(MainActor.self),
                .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            ]
        )
    ]
)
