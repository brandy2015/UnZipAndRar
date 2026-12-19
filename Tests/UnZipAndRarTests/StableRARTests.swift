import Foundation
import UIKit
import XCTest
@testable import UnZipAndRar

final class StableRARTests: XCTestCase {
    @MainActor func testEncryptedRARWithKnownPasswordAndProgress() throws {
        let folder = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: folder) }
        for fixture in ["encrypted", "encrypted-header"] {
            let archive = try url(fixture)
            let output = folder.appendingPathComponent(fixture)
            let library = XYZZipObjcet()
            XCTAssertThrowsError(try library.extractRAR(from: archive, to: output, password: nil))
            XCTAssertFalse(FileManager.default.fileExists(atPath: output.path))
            XCTAssertThrowsError(try library.extractRAR(from: archive, to: output, password: "different"))
            XCTAssertFalse(FileManager.default.fileExists(atPath: output.path))
            var progress = [Double]()
            try library.extractRAR(from: archive, to: output, password: "password", progress: { progress.append($0) })
            let contents = try extractedFiles(output)
            XCTAssertTrue(contents.contains { $0.count == 241 })
            XCTAssertEqual(progress.first, 0)
            XCTAssertEqual(progress.last, 1)
            XCTAssertTrue(zip(progress, progress.dropFirst()).allSatisfy { $0 <= $1 })
        }
    }

    @MainActor func testMultiVolumeRARUsesFirstVolume() throws {
        let folder = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: folder) }
        let output = folder.appendingPathComponent("extracted")
        let library = XYZZipObjcet()
        XCTAssertThrowsError(try library.extractRAR(from: url("volumes.part2"), to: output, password: nil))
        XCTAssertFalse(FileManager.default.fileExists(atPath: output.path))
        try library.extractRAR(from: url("volumes.part1"), to: output, password: nil)
        XCTAssertTrue(try extractedFiles(output).contains { $0.count == 179439 })
    }

    @MainActor func testIncompleteVolumeAndExistingDestinationAreNotPublished() throws {
        let folder = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: folder) }
        let first = folder.appendingPathComponent("volumes.part1.rar")
        try FileManager.default.copyItem(at: url("volumes.part1"), to: first)
        let output = folder.appendingPathComponent("out")
        let library = XYZZipObjcet()
        XCTAssertThrowsError(try library.extractRAR(from: first, to: output, password: nil))
        XCTAssertFalse(FileManager.default.fileExists(atPath: output.path))
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: folder.path), ["volumes.part1.rar"])
        try FileManager.default.createDirectory(at: output, withIntermediateDirectories: false)
        let marker = output.appendingPathComponent("keep.txt")
        try Data("keep".utf8).write(to: marker)
        XCTAssertThrowsError(try library.extractRAR(from: url("encrypted"), to: output, password: "password"))
        XCTAssertEqual(try String(contentsOf: marker, encoding: .utf8), "keep")
    }

    private func extractedFiles(_ directory: URL) throws -> [Data] {
        let fm = FileManager.default
        return try fm.subpathsOfDirectory(atPath: directory.path).compactMap {
            let url = directory.appendingPathComponent($0)
            return try url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile == true ? Data(contentsOf: url) : nil
        }
    }

    private func url(_ name: String) throws -> URL {
        try XCTUnwrap(Bundle.module.url(forResource: name, withExtension: "rar", subdirectory: "Fixtures"))
    }

    private func temporaryDirectory() throws -> URL {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: false)
        return dir
    }
}

