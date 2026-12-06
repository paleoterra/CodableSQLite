import Foundation
import SQLite3

// An actor prevents data races on the documents dictionary. Each entry is the `Task` that
// opens the document, so concurrent requests for one path share a single open instead of
// each creating their own while the first is suspended (actor reentrancy).
public actor CodableSqliteDocumentManager {
    private nonisolated(unsafe) let fileManager: FileManager
    private var documents: [String: Task<SQLDocument, any Error>] = [:]

    public init(fileManager: FileManager = FileManager.default) {
        self.fileManager = fileManager
    }

    public func document(for path: String) async throws -> SQLDocument {
        if let task = documents[path] {
            return try await task.value
        }
        try verifyFileExists(at: path)

        return try await openDocument(at: path, isNew: false)
    }

    public func newDocument(at path: String) async throws -> SQLDocument {
        if let task = documents[path] {
            return try await task.value
        }
        do {
            try verifyFileExists(at: path)
        } catch {
            return try await openDocument(at: path, isNew: true)
        }
        return try await openDocument(at: path, isNew: false)
    }

    // MARK: - Private API

    private func openDocument(at path: String, isNew: Bool) async throws -> SQLDocument {
        let task = Task {
            isNew ? try await SQLDocument(newfile: path) : try await SQLDocument(path: path)
        }
        documents[path] = task
        do {
            return try await task.value
        } catch {
            // Don't cache failures, so a later call can retry.
            if documents[path] == task {
                documents[path] = nil
            }
            throw error
        }
    }

    private nonisolated func verifyFileExists(at path: String) throws {
        if !fileManager.fileExists(atPath: path) {
            throw CodableSQLError.fileNotFound
        }
    }
}
