import Foundation
import UIKit
import XCTest
import Zip
import XYZPathKit
@testable import UnZipAndRar

final class ArchiveSmokeTests: XCTestCase {
    @MainActor func testPasswordProtectedZIPRoundTrip() throws {
        let root = try scratch()
        defer { try? FileManager.default.removeItem(at: root) }
        let text = root.appendingPathComponent("sample.txt")
        let zip = root.appendingPathComponent("sample.zip")
        let destination = root.appendingPathComponent("output")
        try FileManager.default.createDirectory(at: destination, withIntermediateDirectories: true)
        try Data("XYZ ZIP fixture".utf8).write(to: text)
        try Zip.zipFiles(paths: [text], zipFilePath: zip, password: "synthetic-pass", progress: nil)
        let library = XYZZipObjcet()
        XCTAssertEqual(library.isZiporRAR(From: Path(zip.path)), true)
        let output = library.Zip高级解压缩(VC: UIViewController(), From: Path(zip.path), To: Path(destination.path), 密码: "synthetic-pass")
        XCTAssertEqual(try String(contentsOf: output.url.appendingPathComponent("sample.txt"), encoding: .utf8), "XYZ ZIP fixture")
    }

    @MainActor func testRARGreetingContents() throws {
        let root = try scratch()
        defer { try? FileManager.default.removeItem(at: root) }
        let rar = try XCTUnwrap(Bundle.module.url(forResource: "Greeting", withExtension: "rar", subdirectory: "Fixtures"))
        let library = XYZZipObjcet()
        XCTAssertEqual(library.isZiporRAR(From: Path(rar.path)), false)
        let output = library.解压缩RARWithPath(VC: UIViewController(), From: Path(rar.path), To: Path(root.path))
        let entries = try FileManager.default.subpathsOfDirectory(atPath: output.url.path)
        let file = try XCTUnwrap(entries.first { $0.lowercased().hasSuffix(".txt") })
        let text = try String(contentsOf: output.url.appendingPathComponent(file), encoding: .utf8)
        XCTAssertEqual(text, String(repeating: "Hello from UnrarKit!\n", count: 32))
    }

    private func scratch() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }
}
