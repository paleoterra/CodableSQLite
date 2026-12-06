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

    @Test func initNewFile_givenExistingDatabase_thenOpenItAndKeepData() async throws {
        let path = try await TemporaryFiles.makeDatabase()
        defer { TemporaryFiles.remove(path) }
        let original = try await SQLDocument(path: path)
        _ = try await original.executeQuery(query: Query(
            sql: "CREATE TABLE kept (id INTEGER PRIMARY KEY)", mutable: true))
        _ = try await original.executeQuery(query: Query(
            sql: "INSERT INTO kept (id) VALUES (1)", mutable: true))

        let reopened = try await SQLDocument(newfile: path)
        let rows = try await reopened.executeQuery(query: Query(sql: "SELECT id FROM kept"))
        #expect(rows.count == 1)
    }

    @Test func initNewFile_givenMissingDirectory_thenThrowFailedToOpen() async {
        let path = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathComponent("db.sqlite")
            .path

        await #expect(throws: CodableSQLError.failedToOpen) {
            _ = try await SQLDocument(newfile: path)
        }
    }

    @Test func executeQuery_givenDatabaseDeletedAfterOpen_thenThrowFailedToOpen() async throws {
        let path = try await TemporaryFiles.makeDatabase()
        let document = try await SQLDocument(path: path)
        TemporaryFiles.remove(path)

        await #expect(throws: CodableSQLError.failedToOpen) {
            _ = try await document.executeQuery(query: Query(sql: "SELECT 1"))
        }
    }

    @Test func executeQuery_givenWriteOnDeletedDatabase_thenThrowFailedToOpen() async throws {
        let path = try await TemporaryFiles.makeDatabase()
        let document = try await SQLDocument(path: path)
        TemporaryFiles.remove(path)

        await #expect(throws: CodableSQLError.failedToOpen) {
            _ = try await document.executeQuery(query: Query(sql: "CREATE TABLE t (id INTEGER)", mutable: true))
        }
    }

    @Test(arguments: ["", "   ", "-- just a comment", ";"])
    func executeQuery_givenSQLWithNoStatement_thenThrowStatementError(sql: String) async throws {
        let path = try await TemporaryFiles.makeDatabase()
        defer { TemporaryFiles.remove(path) }
        let document = try await SQLDocument(path: path)

        await #expect {
            try await document.executeQuery(query: Query(sql: sql))
        } throws: { error in
            (error as? CodableSQLError)?.isStatementError == true
        }
    }

    /// SQLite compiles only the first statement of a multi-statement string; the rest are ignored.
    @Test func executeQuery_givenMultipleStatements_thenOnlyFirstRuns() async throws {
        let path = try await TemporaryFiles.makeDatabase()
        defer { TemporaryFiles.remove(path) }
        let document = try await SQLDocument(path: path)

        _ = try await document.executeQuery(query: Query(
            sql: "CREATE TABLE first_table (id INTEGER); CREATE TABLE second_table (id INTEGER)",
            mutable: true))

        let tables = try await document.executeQuery(query: Query(
            sql: "SELECT name FROM sqlite_master WHERE type = 'table' ORDER BY name"))
        #expect(tables.map { $0["name"] as? String } == ["first_table"])
    }
}
