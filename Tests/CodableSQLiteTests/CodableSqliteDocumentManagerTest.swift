import CodableSQLite
import Foundation
import Testing

@Suite("CodableSqliteDocumentManager")
struct CodableSqliteDocumentManagerTests {

    @Test func documentFor_givenInvalidPath_thenThrowFileNotFound() async {
        let mockFileManager = MockFileManager()
        mockFileManager.fileExistsAtPathOverrideValue = false
        let testObject = CodableSqliteDocumentManager(fileManager: mockFileManager)

        await #expect(throws: CodableSQLError.fileNotFound) {
            _ = try await testObject.document(for: "test/path")
        }
    }

    @Test func documentAt_givenValidPathWithNonSQLFile_thenThrowInvalidFile() async throws {
        let tempFile = try TemporaryFiles.makeFile(content: "Not a SQLite database")
        defer { TemporaryFiles.remove(tempFile) }

        await #expect(throws: CodableSQLError.invalidFile) {
            _ = try await SQLDocument(path: tempFile)
        }
    }

    @Test func documentAt_givenValidPathWithSQLFile_thenSucceed() async throws {
        let tempFile = try await TemporaryFiles.makeDatabase()
        defer { TemporaryFiles.remove(tempFile) }

        _ = try await SQLDocument(path: tempFile)
    }

    @Test func documentFor_givenDocumentExists_thenReturnSameDocument() async throws {
        let testObject = CodableSqliteDocumentManager()
        let path = try await TemporaryFiles.makeDatabase()
        defer { TemporaryFiles.remove(path) }

        let document1 = try await testObject.document(for: path)
        let document2 = try await testObject.document(for: path)
        #expect(document1 === document2)
    }

    @Test func documentFor_givenTwoDocuments_thenReturnDifferentDocuments() async throws {
        let testObject = CodableSqliteDocumentManager()
        let path1 = try await TemporaryFiles.makeDatabase()
        let path2 = try await TemporaryFiles.makeDatabase()
        defer { TemporaryFiles.remove(path1, path2) }

        let document1 = try await testObject.document(for: path1)
        let document2 = try await testObject.document(for: path2)
        let document3 = try await testObject.document(for: path2)
        #expect(document1 !== document2)
        #expect(document1 !== document3)
        #expect(document2 === document3)
    }

    @Test func newDocumentAt_givenPath_thenCreateFile() async throws {
        let testObject = CodableSqliteDocumentManager()
        let path = TemporaryFiles.uniquePath()
        defer { TemporaryFiles.remove(path) }

        _ = try await testObject.newDocument(at: path)
        #expect(FileManager.default.fileExists(atPath: path))
    }

    @Test func newDocumentAt_givenPathTwice_thenReturnSameDocument() async throws {
        let testObject = CodableSqliteDocumentManager()
        let path = TemporaryFiles.uniquePath()
        defer { TemporaryFiles.remove(path) }

        let document1 = try await testObject.newDocument(at: path)
        let document2 = try await testObject.newDocument(at: path)
        #expect(FileManager.default.fileExists(atPath: path))
        #expect(document1 === document2)
    }

    @Test func newDocumentAt_givenExistingDatabase_thenOpenIt() async throws {
        let testObject = CodableSqliteDocumentManager()
        let path = try await TemporaryFiles.makeDatabase()
        defer { TemporaryFiles.remove(path) }

        _ = try await testObject.newDocument(at: path)
    }

    @Test func documentFor_givenNonSQLiteFile_thenThrowInvalidFile() async throws {
        let testObject = CodableSqliteDocumentManager()
        let path = try TemporaryFiles.makeFile(content: "Not a SQLite database")
        defer { TemporaryFiles.remove(path) }

        await #expect(throws: CodableSQLError.invalidFile) {
            _ = try await testObject.document(for: path)
        }
    }

    @Test func newDocumentAt_givenNonSQLiteFile_thenThrowInvalidFile() async throws {
        let testObject = CodableSqliteDocumentManager()
        let path = try TemporaryFiles.makeFile(content: "Not a SQLite database")
        defer { TemporaryFiles.remove(path) }

        await #expect(throws: CodableSQLError.invalidFile) {
            _ = try await testObject.newDocument(at: path)
        }
    }

    @Test func documentFor_givenFailedOpen_thenFailureIsNotCachedAndRetrySucceeds() async throws {
        let testObject = CodableSqliteDocumentManager()
        let path = try TemporaryFiles.makeFile(content: "Not a SQLite database")
        defer { TemporaryFiles.remove(path) }

        await #expect(throws: CodableSQLError.invalidFile) {
            _ = try await testObject.document(for: path)
        }

        // Replace the bad file with a real database at the same path.
        try FileManager.default.removeItem(atPath: path)
        _ = try await SQLDocument(newfile: path)

        let document = try await testObject.document(for: path)
        let rows = try await document.executeQuery(query: Query(sql: "SELECT 1 AS one"))
        #expect(rows.count == 1)
    }

    @Test func documentFor_givenConcurrentFailedOpens_thenAllThrowAndRetrySucceeds() async throws {
        let testObject = CodableSqliteDocumentManager()
        let path = try TemporaryFiles.makeFile(content: "Not a SQLite database")
        defer { TemporaryFiles.remove(path) }

        let failures = await withTaskGroup(of: Bool.self) { group in
            for _ in 0..<10 {
                group.addTask {
                    do {
                        _ = try await testObject.document(for: path)
                        return false
                    } catch CodableSQLError.invalidFile {
                        return true
                    } catch {
                        return false
                    }
                }
            }
            return await group.reduce(0) { $0 + ($1 ? 1 : 0) }
        }
        #expect(failures == 10)

        try FileManager.default.removeItem(atPath: path)
        _ = try await SQLDocument(newfile: path)
        _ = try await testObject.document(for: path)
    }

    @Test func newDocumentAt_givenFailedOpen_thenRetrySucceeds() async throws {
        let testObject = CodableSqliteDocumentManager()
        let path = try TemporaryFiles.makeFile(content: "Not a SQLite database")
        defer { TemporaryFiles.remove(path) }

        await #expect(throws: CodableSQLError.invalidFile) {
            _ = try await testObject.newDocument(at: path)
        }

        try FileManager.default.removeItem(atPath: path)
        _ = try await testObject.newDocument(at: path)
        #expect(FileManager.default.fileExists(atPath: path))
    }
}
