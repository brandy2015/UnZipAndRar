# UnZipAndRar SwiftPM / 支持说明
iOS/iPadOS 18+, Swift 6, Swift tools 6.2+. In Xcode Add Package Dependencies choose the `spm-ios18` branch. This is not a stable release.

```swift
.package(url: "https://github.com/brandy2015/UnZipAndRar.git", branch: "spm-ios18")
.product(name: "UnZipAndRar", package: "UnZipAndRar")
// source:
import UnZipAndRar
```

- 保留 ZIP、带密码 ZIP 和 RAR 路径。SPM 固定 Zip 2.1.1 与 UnrarKit 2.11.0-beta2；RAR 预发布版本只在迁移分支，不应用到稳定包。
- The older UnrarKit 2.9/2.10 tags do not expose SwiftPM. Test RAR coverage and wait for a stable compatible version before shipping.
- 验证 / Validation: M6-2 / Xcode 27.3 / Swift 6.4.4, iOS 18 deployment target. Existing iOS 27.3 simulator passed two tests: password-protected ZIP round trip and exact RAR fixture extraction.
- Original Podspec remains available; do not link both the Pod and SPM in one target.
- Hosted CI, iOS 18 physical runtime, full Pods integration, and signed release archive not verified.
