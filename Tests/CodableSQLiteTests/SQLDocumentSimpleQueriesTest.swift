import CodableSQLite
import Foundation
import Testing

@Suite("SQLDocument simple queries")
final class SQLDocumentSimpleQueriesTests {
    let testObject: SQLDocument
    let path: String

    init() async throws {
        path = try await TemporaryFiles.makeDatabase()
        testObject = try await SQLDocument(path: path)
    }

    deinit {
        TemporaryFiles.remove(path)
    }

    @Test func executeQuery_givenCreateTable_thenReturnNoRows() async throws {
        let sql = """
        CREATE TABLE IF NOT EXISTS table1 (
            column1 integer PRIMARY KEY,
            column2 text NOT NULL,
            column_3 float DEFAULT 0
        )
        """
        let query = Query(sql: sql, mutable: true)
        let result = try await testObject.executeQuery(query: query)
        #expect(result.isEmpty)
    }
}
