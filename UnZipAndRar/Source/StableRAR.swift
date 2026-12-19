#if SWIFT_PACKAGE
import Foundation
import Unrar
internal import Cunrar

extension XYZZipObjcet {
    enum RARFailure: Error {
        case passwordRequired, wrongPassword, notFirstVolume, invalidEntry, incomplete, destinationExists
    }

    /// The stable Swift wrapper doesn't abort its volume callback when a part is missing.
    /// Preflight the set with the dependency's same public UnRAR C API and abort on a missing part.
    private func validateVolumeSet(_ source: URL, password: String?) throws {
        var options = RAROpenArchiveDataEx()
        options.OpenMode = UInt32(RAR_OM_EXTRACT)
        let handle = source.path.utf8CString.withUnsafeBufferPointer { path in
            options.ArcName = UnsafeMutablePointer(mutating: path.baseAddress)
            return RAROpenArchiveEx(&options)
        }
        guard let handle else { throw RARFailure.incomplete }
        defer { RARCloseArchive(handle) }
        guard options.OpenResult == ERAR_SUCCESS else { throw RARFailure.incomplete }
        if let password, !password.isEmpty {
            password.utf8CString.withUnsafeBufferPointer { value in
                RARSetPassword(handle, UnsafeMutablePointer(mutating: value.baseAddress))
            }
        }
        let callback: UNRARCALLBACK = { message, _, _, action in
            if (message == UCM_CHANGEVOLUME.rawValue || message == UCM_CHANGEVOLUMEW.rawValue),
                action == RAR_VOL_ASK { return -1 }
            if message == UCM_NEEDPASSWORD.rawValue || message == UCM_NEEDPASSWORDW.rawValue { return -1 }
            return 0
        }
        RARSetCallback(handle, callback, 0)
        var header = RARHeaderDataEx()
        while true {
            let next = RARReadHeaderEx(handle, &header)
            if next == ERAR_END_ARCHIVE { return }
            if next == ERAR_BAD_PASSWORD || next == ERAR_MISSING_PASSWORD { throw RARFailure.wrongPassword }
            guard next == ERAR_SUCCESS else { throw RARFailure.incomplete }
            let result = RARProcessFile(handle, RAR_TEST, nil, nil)
            if result == ERAR_BAD_PASSWORD || result == ERAR_MISSING_PASSWORD { throw RARFailure.wrongPassword }
            guard result == ERAR_SUCCESS else { throw RARFailure.incomplete }
        }
    }

    /// Extract into a staging directory so a failed archive never leaves a partial result.
    func extractRAR(from source: URL, to destination: URL, password: String?, progress: ((Double) -> Void)? = nil) throws {
        let archive = try Archive(fileURL: source, password: password)
        if archive.isVolume && !archive.isFirstVolume { throw RARFailure.notFirstVolume }
        if archive.isHeaderEncrypted && (password?.isEmpty ?? true) { throw RARFailure.passwordRequired }
        if archive.isVolume { try validateVolumeSet(source, password: password) }
        let entries: [Entry]
        do {
            entries = try archive.entries()
        } catch {
            if archive.isHeaderEncrypted { throw RARFailure.wrongPassword }
            throw error
        }
        if entries.contains(where: \.encrypted) && (password?.isEmpty ?? true) { throw RARFailure.passwordRequired }
        let fm = FileManager.default
        guard !fm.fileExists(atPath: destination.path) else { throw RARFailure.destinationExists }
        let parent = destination.deletingLastPathComponent()
        try fm.createDirectory(at: parent, withIntermediateDirectories: true)
        let staging = parent.appendingPathComponent(".unrar-" + UUID().uuidString, isDirectory: true)
        try fm.createDirectory(at: staging, withIntermediateDirectories: false)
        defer { try? fm.removeItem(at: staging) }

        let total = entries.reduce(0.0) { $0 + ($1.directory ? 0 : Double($1.uncompressedSize)) }
        var finished = 0.0
        var writtenEntries = Set<String>()
        progress?(0)
        for entry in entries {
            let name = entry.fileName.replacingOccurrences(of: "\\", with: "/")
            let core = entry.directory && name.hasSuffix("/") ? String(name.dropLast()) : name
            let parts = core.split(separator: "/", omittingEmptySubsequences: false)
            guard !parts.isEmpty, parts.allSatisfy({ !$0.isEmpty && $0 != "." && $0 != ".." && !$0.contains(":") }),
                  entry.uncompressedSize <= UInt64(Int64.max),
                  writtenEntries.insert(core.precomposedStringWithCanonicalMapping.lowercased()).inserted else {
                throw RARFailure.invalidEntry
            }
            let target = parts.reduce(staging) { $0.appendingPathComponent(String($1)) }
            if entry.directory {
                try fm.createDirectory(at: target, withIntermediateDirectories: true)
                continue
            }
            try fm.createDirectory(at: target.deletingLastPathComponent(), withIntermediateDirectories: true)
            guard !fm.fileExists(atPath: target.path), fm.createFile(atPath: target.path, contents: nil) else {
                throw RARFailure.invalidEntry
            }
            let output = try FileHandle(forWritingTo: target)
            defer { try? output.close() }
            var written: UInt64 = 0
            var failure: Error?
            do {
                try archive.extract(entry) { chunk, tracker in
                    guard failure == nil else { return }
                    let count = UInt64(chunk.count)
                    guard count <= entry.uncompressedSize - written else {
                        failure = RARFailure.incomplete
                        tracker.cancel()
                        return
                    }
                    do {
                        try output.write(contentsOf: chunk)
                        written += count
                        if total > 0 { progress?(min(0.999, (finished + Double(written)) / total)) }
                    } catch {
                        failure = error
                        tracker.cancel()
                    }
                }
            } catch {
                if let failure { throw failure }
                if entry.encrypted, case UnrarError.unknown = error { throw RARFailure.wrongPassword }
                throw error
            }
            if let failure { throw failure }
            guard written == entry.uncompressedSize else { throw RARFailure.incomplete }
            try output.synchronize()
            finished += Double(written)
        }
        try fm.moveItem(at: staging, to: destination)
        progress?(1)
    }
}
#endif

