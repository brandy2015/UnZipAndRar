// swift-tools-version: 6.2
import PackageDescription
let package = Package(
 name: "UnZipAndRar", platforms: [.iOS(.v18)],
 products: [.library(name: "UnZipAndRar", targets: ["UnZipAndRar"])],
 dependencies: [
  .package(url: "https://github.com/marmelroy/Zip.git", exact: "2.1.1"),
  .package(url: "https://github.com/mtgto/Unrar.swift.git", exact: "0.5.5"),
  .package(url: "https://github.com/brandy2015/XYZTimeKit.git", branch: "main"),
  .package(url: "https://github.com/brandy2015/XYZPathKit.git", branch: "main"),
 ],
 targets: [.target(name: "UnZipAndRar", dependencies: [
  .product(name: "Zip", package: "Zip"),
  .product(name: "Unrar", package: "Unrar.swift"),
  .product(name: "XYZTimeKit", package: "XYZTimeKit"),
  .product(name: "XYZPathKit", package: "XYZPathKit"),
 ], path: "UnZipAndRar/Source", swiftSettings: [.defaultIsolation(MainActor.self)]),
  .testTarget(name: "UnZipAndRarTests", dependencies: ["UnZipAndRar", .product(name: "Zip", package: "Zip"), .product(name: "XYZPathKit", package: "XYZPathKit")], resources: [.copy("Fixtures")])
 ],
 swiftLanguageModes: [.v6]
)
