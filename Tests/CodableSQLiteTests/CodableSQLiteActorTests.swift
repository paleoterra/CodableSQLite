import CodableSQLite
import Foundation
import Testing

// The deprecated `CodableSQLite` API is still shipped, so it stays covered until it is removed.
// All uses go through this alias so the deprecation is acknowledged in one place.
typealias LegacyCodableSQLite = CodableSQLite

@Suite("CodableSQLite actor (deprecated)")
final class CodableSQLiteActorTests {
    let path: String

    /// Creates a database seeded with a small table, using `SQLDocument` for the writes
    /// because the `CodableSQLite` actor opens files read-only.
    init() async throws {
        path = try await TemporaryFiles.makeDatabase()
        let seed = try await SQLDocument(path: path)
        _ = try await seed.executeQuery(query: Query(
            sql: "CREATE TABLE people (id INTEGER PRIMARY KEY, name TEXT NOT NULL, score REAL)",
            mutable: true))
        for (id, name, score) in [(1, "Ada", 99.5), (2, "Grace", 98.0), (3, "Linus", 90.25)] {
            _ = try await seed.executeQuery(query: QueryWithBinding(
                sql: "INSERT INTO people (id, name, score) VALUES (?, ?, ?)",
                mutable: true,
                bindings: [id, name, score]))
        }
    }

    deinit {
        TemporaryFiles.remove(path)
    }

    // MARK: - Setup

    @Test func setFile_givenMissingFile_thenThrowFileNotFound() async {
        let testObject = LegacyCodableSQLite()
        await #expect(throws: CodableSQLError.fileNotFound) {
            try await testObject.setFile(path: "/no/such/file.sqlite")
        }
    }

    @Test func initWithPath_givenMissingFile_thenThrowFileNotFound() async {
        await #expect(throws: CodableSQLError.fileNotFound) {
            _ = try await LegacyCodableSQLite(path: "/no/such/file.sqlite")
        }
    }

    @Test func setFile_givenExistingFile_thenQueriesSucceed() async throws {
        let testObject = LegacyCodableSQLite()
        try await testObject.setFile(path: path)
        let rows = try await testObject.executeQuery(query: Query(sql: "SELECT * FROM people"))
        #expect(rows.count == 3)
    }

    // MARK: - Queries

    @Test func executeQuery_returnsRowsWithTypedValues() async throws {
        let testObject = try await LegacyCodableSQLite(path: path)
        let rows = try await testObject.executeQuery(query: Query(sql: "SELECT * FROM people ORDER BY id"))

        #expect(rows.count == 3)
        #expect(rows[0]["id"] as? Int64 == 1)
        #expect(rows[0]["name"] as? String == "Ada")
        #expect(rows[0]["score"] as? Double == 99.5)
        #expect(rows[2]["name"] as? String == "Linus")
    }

    @Test func executeQuery_withBindings_filtersRows() async throws {
        let testObject = try await LegacyCodableSQLite(path: path)
        let query = QueryWithBinding(sql: "SELECT name FROM people WHERE score > ? ORDER BY id", bindings: [95.0])
        let rows = try await testObject.executeQuery(query: query)

        #expect(rows.map { $0["name"] as? String } == ["Ada", "Grace"])
    }

    @Test func executeQuery_givenNoMatches_thenReturnEmptyArray() async throws {
        let testObject = try await LegacyCodableSQLite(path: path)
        let query = QueryWithBinding(sql: "SELECT * FROM people WHERE name = ?", bindings: ["Nobody"])
        let rows = try await testObject.executeQuery(query: query)
        #expect(rows.isEmpty)
    }

    @Test func executeDataQuery_returnsDecodableJSON() async throws {
        let testObject = try await LegacyCodableSQLite(path: path)
        let data = try await testObject.executeDataQuery(
            query: Query(sql: "SELECT name, score FROM people ORDER BY id"))

        struct Person: Codable, Equatable {
            var name: String
            var score: Double
        }
        let people = try JSONDecoder().decode([Person].self, from: data)
        #expect(people == [
            Person(name: "Ada", score: 99.5),
            Person(name: "Grace", score: 98.0),
            Person(name: "Linus", score: 90.25)
        ])
    }

    // MARK: - Errors

    @Test func executeQuery_givenInvalidSQL_thenThrow() async throws {
        let testObject = try await LegacyCodableSQLite(path: path)
        await #expect {
            try await testObject.executeQuery(query: Query(sql: "SELEKT nonsense"))
        } throws: { error in
            guard let error = error as? CodableSQLError else { return false }
            return error.isStatementError || error.isSQLiteError
        }
    }

    @Test func executeQuery_givenTooManyBindings_thenThrowBindingError() async throws {
        let testObject = try await LegacyCodableSQLite(path: path)
        let query = QueryWithBinding(sql: "SELECT * FROM people WHERE id = ?", bindings: [1, 2])
        await #expect {
            try await testObject.executeQuery(query: query)
        } throws: { error in
            (error as? CodableSQLError)?.isBindingError == true
        }
    }

    @Test func executeQuery_isReadOnly_writesThrowAndLeaveDataUnchanged() async throws {
        let testObject = try await LegacyCodableSQLite(path: path)
        let delete = Query(sql: "DELETE FROM people", mutable: true)
        await #expect(throws: (any Error).self) {
            _ = try await testObject.executeQuery(query: delete)
        }

        let rows = try await testObject.executeQuery(query: Query(sql: "SELECT * FROM people"))
        #expect(rows.count == 3)
    }

    @Test func executeQuery_givenBlobColumn_thenReturnBase64String() async throws {
        let testObject = try await LegacyCodableSQLite(path: path)
        let rows = try await testObject.executeQuery(query: Query(sql: "SELECT X'48656C6C6F' AS payload"))
        #expect(rows.count == 1)
        #expect(rows[0]["payload"] as? String == Data("Hello".utf8).base64EncodedString())
    }

    @Test func executeQuery_givenNullColumn_thenKeyIsOmitted() async throws {
        let testObject = try await LegacyCodableSQLite(path: path)
        let rows = try await testObject.executeQuery(query: Query(sql: "SELECT NULL AS missing, 1 AS one"))
        #expect(rows.count == 1)
        #expect(rows[0].keys.contains("missing") == false)
        #expect(rows[0]["one"] as? Int64 == 1)
    }
}
