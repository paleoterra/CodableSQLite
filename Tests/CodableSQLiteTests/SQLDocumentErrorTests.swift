import CodableSQLite
import Foundation
import Testing

@Suite("SQLDocument error handling")
final class SQLDocumentErrorTests {
    let testObject: SQLDocument
    let path: String

    init() async throws {
        path = try await TemporaryFiles.makeDatabase()
        testObject = try await SQLDocument(path: path)
        _ = try await testObject.executeQuery(query: Query(
            sql: "CREATE TABLE items (id INTEGER PRIMARY KEY, name TEXT NOT NULL)",
            mutable: true))
    }

    deinit {
        TemporaryFiles.remove(path)
    }

    @Test func invalidSQL_thenThrowSQLiteError() async {
        await #expect {
            try await testObject.executeQuery(query: Query(sql: "SELEKT nonsense"))
        } throws: { error in
            (error as? CodableSQLError)?.isSQLiteError == true
        }
    }

    @Test func unknownTable_thenThrowSQLiteError() async {
        await #expect {
            try await testObject.executeQuery(query: Query(sql: "SELECT * FROM missing_table"))
        } throws: { error in
            (error as? CodableSQLError)?.isSQLiteError == true
        }
    }

    @Test func moreBindingsThanPlaceholders_thenThrowBindingError() async {
        let query = QueryWithBinding(sql: "SELECT * FROM items WHERE id = ?", bindings: [1, 2])
        await #expect {
            try await testObject.executeQuery(query: query)
        } throws: { error in
            (error as? CodableSQLError)?.isBindingError == true
        }
    }

    @Test func fewerBindingsThanPlaceholders_thenUnboundValuesAreNull() async throws {
        let query = QueryWithBinding(sql: "SELECT ? AS a, ? AS b", bindings: [7])
        let rows = try await testObject.executeQuery(query: query)
        #expect(rows.count == 1)
        #expect(rows[0]["a"] as? Int64 == 7)
        #expect(rows[0]["b"] == nil)
    }

    @Test func notNullViolation_thenThrowSQLiteError() async {
        let query = QueryWithBinding(
            sql: "INSERT INTO items (id, name) VALUES (?, ?)",
            mutable: true,
            bindings: [1, Optional<String>.none])
        await #expect {
            try await testObject.executeQuery(query: query)
        } throws: { error in
            (error as? CodableSQLError)?.isSQLiteError == true
        }
    }

    @Test func duplicatePrimaryKey_thenThrowSQLiteError() async throws {
        let insert = QueryWithBinding(
            sql: "INSERT INTO items (id, name) VALUES (?, ?)",
            mutable: true,
            bindings: [1, "first"])
        _ = try await testObject.executeQuery(query: insert)

        await #expect {
            try await testObject.executeQuery(query: insert)
        } throws: { error in
            (error as? CodableSQLError)?.isSQLiteError == true
        }
    }

    @Test func writeWithNonMutableQuery_thenThrowAndLeaveDataUnchanged() async throws {
        let insert = QueryWithBinding(
            sql: "INSERT INTO items (id, name) VALUES (?, ?)",
            mutable: false,
            bindings: [1, "blocked"])
        await #expect {
            try await testObject.executeQuery(query: insert)
        } throws: { error in
            (error as? CodableSQLError)?.isSQLiteError == true
        }

        let rows = try await testObject.executeQuery(query: Query(sql: "SELECT * FROM items"))
        #expect(rows.isEmpty)
    }

    @Test func documentRemainsUsableAfterError() async throws {
        _ = try? await testObject.executeQuery(query: Query(sql: "SELEKT nonsense"))
        let rows = try await testObject.executeQuery(query: Query(sql: "SELECT 1 AS one"))
        #expect(rows.count == 1)
    }
}
