// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Cortado",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "Cortado", targets: ["Cortado"]),
    ],
    targets: [
        .executableTarget(
            name: "Cortado",
            path: "Sources/Cortado"
        ),
        .testTarget(
            name: "CortadoTests",
            dependencies: ["Cortado"],
            path: "Tests/CortadoTests"
        ),
    ]
)
