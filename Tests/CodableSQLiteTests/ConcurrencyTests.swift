import CodableSQLite
import Foundation
import Testing

@Suite("Concurrency")
struct ConcurrencyTests {

    @Test func parallelInserts_onOneDocument_areAllPersisted() async throws {
        let path = try await TemporaryFiles.makeDatabase()
        defer { TemporaryFiles.remove(path) }
        let document = try await SQLDocument(path: path)
        _ = try await document.executeQuery(query: Query(
            sql: "CREATE TABLE numbers (id INTEGER PRIMARY KEY, value INTEGER)",
            mutable: true))

        let count = 50
        try await withThrowingTaskGroup(of: Void.self) { group in
            for index in 1...count {
                group.addTask {
                    let insert = QueryWithBinding(
                        sql: "INSERT INTO numbers (id, value) VALUES (?, ?)",
                        mutable: true,
                        bindings: [index, index * 2])
                    _ = try await document.executeQuery(query: insert)
                }
            }
            try await group.waitForAll()
        }

        let rows = try await document.executeQuery(
            query: Query(sql: "SELECT COUNT(*) AS total, SUM(value) AS sum FROM numbers"))
        #expect(rows[0]["total"] as? Int64 == Int64(count))
        #expect(rows[0]["sum"] as? Int64 == Int64(count * (count + 1)))
    }

    @Test func parallelReadsAndWrites_doNotFail() async throws {
        let path = try await TemporaryFiles.makeDatabase()
        defer { TemporaryFiles.remove(path) }
        let document = try await SQLDocument(path: path)
        _ = try await document.executeQuery(query: Query(
            sql: "CREATE TABLE log (id INTEGER PRIMARY KEY, message TEXT)",
            mutable: true))

        try await withThrowingTaskGroup(of: Void.self) { group in
            for index in 1...25 {
                group.addTask {
                    let insert = QueryWithBinding(
                        sql: "INSERT INTO log (id, message) VALUES (?, ?)",
                        mutable: true,
                        bindings: [index, "message \(index)"])
                    _ = try await document.executeQuery(query: insert)
                }
                group.addTask {
                    _ = try await document.executeQuery(query: Query(sql: "SELECT * FROM log"))
                }
            }
            try await group.waitForAll()
        }

        let rows = try await document.executeQuery(query: Query(sql: "SELECT * FROM log"))
        #expect(rows.count == 25)
    }

    @Test func manager_givenParallelRequestsForSamePath_thenReturnOneDocument() async throws {
        let path = try await TemporaryFiles.makeDatabase()
        defer { TemporaryFiles.remove(path) }
        let manager = CodableSqliteDocumentManager()

        let documents = try await withThrowingTaskGroup(of: SQLDocument.self) { group in
            for _ in 0..<20 {
                group.addTask { try await manager.document(for: path) }
            }
            return try await group.reduce(into: [SQLDocument]()) { $0.append($1) }
        }

        #expect(documents.count == 20)
        let first = try #require(documents.first)
        #expect(documents.allSatisfy { $0 === first })
    }
}
