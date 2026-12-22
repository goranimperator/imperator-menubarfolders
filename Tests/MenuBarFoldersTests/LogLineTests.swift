import Foundation
import Testing

struct LogLineTests {
    /// NSLog reads its first argument as a format. An error names its file as a URL, and the `%20S`
    /// in "Application%20Support" is a format code: it was read as a string that was never passed.
    @Test func noLogLineHasAValueInItsFormat() throws {
        let repo = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent()
        let sources = repo.appending(path: "Sources")
        let files = try FileManager.default.subpathsOfDirectory(atPath: sources.path(percentEncoded: false))
            .filter { $0.hasSuffix(".swift") }
        #expect(!files.isEmpty)
        let wrong = try files.filter {
            try String(contentsOf: sources.appending(path: $0), encoding: .utf8).contains(/NSLog\("[^"\n]*\\\(/)
        }
        #expect(wrong == [])
    }
}
