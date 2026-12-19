# SwiftPM / 支持说明

Xcode → Add Package Dependencies → `https://github.com/brandy2015/UnZipAndRar.git` → Branch: `main`，选择 `UnZipAndRar`。最低 iOS/iPadOS 18，Swift 6 语言模式，工具链 6.2+。

```swift
.package(url: "https://github.com/brandy2015/UnZipAndRar.git", branch: "main")
```

- ZIP 使用 Zip 2.1.1；RAR 使用正式版 Unrar.swift 0.5.5（UnRAR 7.30），不再依赖 UnrarKit beta。
- RAR 文件分块写盘，全部完成后才发布输出。支持普通 RAR、文件加密、头部加密和从第一卷打开的分卷 RAR；用已知密码解压，不支持创建 RAR。
- 仅维护 SwiftPM。已有 CocoaPods 版本、标签和旧兼容代码保留，不再发布 Pod 更新；勿在同一目标混用。iOS 18 真机、往年的特定归档格式和签名 App 未在本轮验收。

- M6-2 / Xcode 27.3: iOS 18 deployment target, dual-architecture build with the other 21 SwiftPM libraries. Five iOS 27.3 simulator tests passed: ZIP, plain RAR, encrypted files/headers, valid split RAR, and failure without partial output when a volume is missing.
