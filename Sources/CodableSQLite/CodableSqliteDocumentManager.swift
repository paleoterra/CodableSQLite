import Foundation
import SQLite3

// Swift 6: Make this an actor to prevent data races on the documents dictionary
// This is backwards compatible with Swift 5 which also supports actors
public actor CodableSqliteDocumentManager {
    private nonisolated(unsafe) let fileManager: FileManager
    private var documents: [String: SQLDocument] = [:]

    public init(fileManager: FileManager = FileManager.default) {
        self.fileManager = fileManager
    }

    public func document(for path: String) async throws -> SQLDocument {
        if let document = documents[path] {
            return document
        }
        try verifyFileExists(at: path)

        return try await openDocument(at: path)
    }

    public func newDocument(at path: String) async throws -> SQLDocument {
        if let document = documents[path] {
            return document
        }
        do {
            try verifyFileExists(at: path)
        } catch {
            return try await openNewDocument(at: path)
        }
        return try await openDocument(at: path)
    }

    // MARK: - Private API

    private func openDocument(at path: String) async throws -> SQLDocument {
        let file = try await SQLDocument(path: path)
        documents[path] = file
        return file
    }

    private func openNewDocument(at path: String) async throws -> SQLDocument {
        let file = try await SQLDocument(newfile: path)
        documents[path] = file
        return file
    }

    private nonisolated func verifyFileExists(at path: String) throws {
        if !fileManager.fileExists(atPath: path) {
            throw CodableSQLError.fileNotFound
        }
    }
}
