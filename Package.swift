// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "PhilonetReadingTimer",
    platforms: [
        .iOS(.v15),
        .macOS(.v12)
    ],
    products: [
        .library(
            name: "PhilonetReadingTimer",
            targets: ["PhilonetReadingTimer"]
        )
    ],
    targets: [
        .target(
            name: "PhilonetReadingTimer",
            path: "PhilonetReadingTimer/PhilonetReadingTimer",
            exclude: [
                "App",
                "Views",
                "ViewModels",
                "Services/ReadingTimerManager.swift"
            ],
            sources: [
                "Models/Article.swift",
                "Services/MergeEngine.swift",
                "Services/PersistenceManager.swift",
                "Services/DebugLogger.swift"
            ]
        ),
        .testTarget(
            name: "PhilonetReadingTimerTests",
            dependencies: ["PhilonetReadingTimer"],
            path: "PhilonetReadingTimerTests",
            exclude: [
                "ReadingTimerManagerTests.swift"
            ],
            sources: [
                "MergeEngineTests.swift",
                "PersistenceManagerTests.swift"
            ]
        )
    ]
)
