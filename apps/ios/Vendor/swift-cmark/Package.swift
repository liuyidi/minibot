// swift-tools-version:5.3
// Vendored subset: library products only (no bin/api_test executables).

import PackageDescription

#if os(Windows)
    let cSettings: [CSetting] = [
        .define("CMARK_GFM_STATIC_DEFINE", .when(platforms: [.windows])),
        .define("CMARK_THREADING"),
    ]
#else
    let cSettings: [CSetting] = [
        .define("CMARK_THREADING"),
    ]
#endif

let package = Package(
    name: "cmark-gfm",
    products: [
        .library(
            name: "cmark-gfm",
            targets: ["cmark-gfm"]),
        .library(
            name: "cmark-gfm-extensions",
            targets: ["cmark-gfm-extensions"]),
    ],
    targets: [
        .target(name: "cmark-gfm",
          path: "src",
          exclude: [
            "scanners.re",
            "libcmark-gfm.pc.in",
            "CMakeLists.txt",
          ],
          cSettings: cSettings
        ),
        .target(name: "cmark-gfm-extensions",
          dependencies: [
            "cmark-gfm",
          ],
          path: "extensions",
          exclude: [
            "CMakeLists.txt",
            "ext_scanners.re",
          ],
          cSettings: cSettings
        ),
    ]
)
