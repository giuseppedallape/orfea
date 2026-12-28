import Foundation
import Testing
@testable import PlexKit

struct DownloadFilesTests {
    /// Downloads live in "Application Support": a space, which `URL.path()` encodes.
    @Test func findsFilesInFoldersWithSpaces() throws {
        let folder = URL.temporaryDirectory.appending(path: "Application Support \(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = folder.appending(path: "server~1.flac")
        #expect(DownloadFiles.existing(file) == nil)
        try Data([1]).write(to: file)
        #expect(DownloadFiles.existing(file) == file)
    }
}
