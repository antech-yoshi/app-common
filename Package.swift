// swift-tools-version: 5.10
import PackageDescription

// 自作の Mac アプリで共通に使う部品（GitHub の Release からの更新と、iCloud Drive での設定の同期）。
// 各アプリには Sources/AppCommon をそのまま写して使う（scripts/copy-to.sh）。ここは、その元と試しのための置き場。
let package = Package(
    name: "AppCommon",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "AppCommon", targets: ["AppCommon"]),
    ],
    targets: [
        .target(name: "AppCommon"),
        .testTarget(name: "AppCommonTests", dependencies: ["AppCommon"]),
    ]
)
