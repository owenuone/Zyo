// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Zyo",
    platforms: [.macOS(.v26)],
    targets: [
        .target(name: "ZyoCore"),
        // Homebrew librime（brew install librime），通过 pkg-config 找头文件和库
        .systemLibrary(name: "CRime", pkgConfig: "rime", providers: [.brew(["librime"])]),
        .executableTarget(
            name: "Zyo",
            dependencies: ["ZyoCore", "CRime"],
            // IMKit / Translation 的 SDK 类型缺少 Sendable 标注，严格并发检查会误报
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        // 分发包里的图形安装器（安装字游.app），make dist 组装
        .executableTarget(name: "ZyoInstaller"),
        .testTarget(
            name: "ZyoCoreTests",
            dependencies: ["ZyoCore"]
        ),
    ]
)
