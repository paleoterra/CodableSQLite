import CodableSQLite
import Foundation
import Testing

@Suite("SQLDocument")
struct SQLDocumentTests {

    @Test func initWithInvalidPath_thenThrow() async {
        await #expect(throws: (any Error).self) {
            _ = try await SQLDocument(path: "bad/path")
        }
    }

    @Test func initNewFile_givenTextFileExists_thenThrow() async throws {
        let path = try TemporaryFiles.makeFile(content: "Cheese")
        defer { TemporaryFiles.remove(path) }

        await #expect(throws: CodableSQLError.invalidFile) {
            _ = try await SQLDocument(newfile: path)
        }
    }
}
