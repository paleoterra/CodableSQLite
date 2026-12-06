import CodableSQLite
import Foundation
import Testing

@Suite("Query results")
final class QueryResultTests {
    let testObject: SQLDocument
    let path: String

    init() async throws {
        path = try await TemporaryFiles.makeDatabase()
        testObject = try await SQLDocument(path: path)
        _ = try await testObject.executeQuery(query: Query(
            sql: """
            CREATE TABLE example (
                id INTEGER PRIMARY KEY,
                name TEXT NOT NULL,
                value REAL NOT NULL,
                value2 INTEGER
            )
            """,
            mutable: true))
    }

    deinit {
        TemporaryFiles.remove(path)
    }

    private func insert(id: Int, name: String, value: Double, value2: Int?) async throws {
        let query = QueryWithBinding(
            sql: "INSERT INTO example (id, name, value, value2) VALUES (?, ?, ?, ?)",
            mutable: true,
            bindings: [id, name, value, value2])
        _ = try await testObject.executeQuery(query: query)
    }

    // MARK: - Rows

    @Test func select_givenNoRows_thenReturnEmptyArray() async throws {
        let rows = try await testObject.executeQuery(query: Query(sql: "SELECT * FROM example"))
        #expect(rows.isEmpty)
    }

    @Test func select_givenMultipleRows_thenReturnAllInOrder() async throws {
        for index in 1...5 {
            try await insert(id: index, name: "row \(index)", value: Double(index) / 2, value2: index * 10)
        }

        let rows = try await testObject.executeQuery(query: Query(sql: "SELECT * FROM example ORDER BY id"))
        #expect(rows.count == 5)
        #expect(rows.map { $0["name"] as? String } == (1...5).map { "row \($0)" })
        #expect(rows.map { $0["value"] as? Double } == (1...5).map { Double($0) / 2 })
    }

    @Test func select_givenNullColumn_thenKeyIsOmitted() async throws {
        try await insert(id: 1, name: "has null", value: 1.5, value2: nil)

        let rows = try await testObject.executeQuery(query: Query(sql: "SELECT * FROM example"))
        #expect(rows.count == 1)
        #expect(rows[0]["name"] as? String == "has null")
        #expect(rows[0].keys.contains("value2") == false)
    }

    @Test func select_givenBlobColumn_thenReturnBase64String() async throws {
        let rows = try await testObject.executeQuery(query: Query(sql: "SELECT X'48656C6C6F' AS payload"))
        #expect(rows.count == 1)
        #expect(rows[0]["payload"] as? String == Data("Hello".utf8).base64EncodedString())
    }

    // MARK: - JSON

    @Test func executeDataQuery_thenDecodeIntoCodableType() async throws {
        try await insert(id: 1, name: "first", value: 1.5, value2: 7)
        try await insert(id: 2, name: "second", value: 2.5, value2: nil)

        let data = try await testObject.executeDataQuery(
            query: Query(sql: "SELECT * FROM example ORDER BY id"))
        let decoded = try JSONDecoder().decode([ExampleStruct].self, from: data)

        #expect(decoded.count == 2)
        #expect(decoded[0].id == 1)
        #expect(decoded[0].name == "first")
        #expect(decoded[0].value == 1.5)
        #expect(decoded[0].value2 == 7)
        #expect(decoded[1].name == "second")
        #expect(decoded[1].value2 == nil)
    }

    @Test func executeDataQuery_givenNoRows_thenReturnEmptyJSONArray() async throws {
        let data = try await testObject.executeDataQuery(query: Query(sql: "SELECT * FROM example"))
        let decoded = try JSONDecoder().decode([ExampleStruct].self, from: data)
        #expect(decoded.isEmpty)
    }

    @Test func executeDataQuery_givenBlob_thenJSONContainsBase64() async throws {
        let data = try await testObject.executeDataQuery(query: Query(sql: "SELECT X'0102FF' AS payload"))
        let decoded = try JSONDecoder().decode([[String: String]].self, from: data)
        #expect(decoded == [["payload": Data([0x01, 0x02, 0xFF]).base64EncodedString()]])
    }

    // MARK: - Integer range

    @Test func largeInteger_roundTripsAsInt64() async throws {
        let big: Int64 = 5_000_000_000
        let query = QueryWithBinding(sql: "SELECT ? AS big", bindings: [big])
        let rows = try await testObject.executeQuery(query: query)

        #expect(rows.count == 1)
        #expect(rows[0]["big"] as? Int64 == big)
    }
}
