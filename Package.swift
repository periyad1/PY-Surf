// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "PYSurf",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "PYSurf",
            path: "Sources/PYSurf",
            linkerSettings: [
                .linkedFramework("WebKit"),
                .linkedFramework("LocalAuthentication"),
                .linkedFramework("Security"),
                .linkedFramework("PDFKit"),
                .linkedFramework("UserNotifications"),
            ]
        )
    ]
)
