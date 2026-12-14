// swift-tools-version:6.0
// HwpKit — Swift에서 hwpcore(Rust) 정적 라이브러리를 쓰는 얇은 래퍼.
// 앱(Xcode 프로젝트)과 Quick Look 확장이 이 패키지를 공유한다.
import PackageDescription

let coreLibDir = Context.packageDirectory + "/../../core/target/release"

let package = Package(
    name: "HwpKit",
    platforms: [.macOS(.v14)],
    products: [.library(name: "HwpKit", targets: ["HwpKit"])],
    targets: [
        .target(
            name: "CHwpCore",
            linkerSettings: [.unsafeFlags(["-L", coreLibDir]), .linkedLibrary("hwpcore")]
        ),
        .target(name: "HwpKit", dependencies: ["CHwpCore"]),
        .testTarget(name: "HwpKitTests", dependencies: ["HwpKit"]),
    ]
)
