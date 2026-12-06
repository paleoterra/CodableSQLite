import CodableSQLite
import Foundation

/// Helpers for creating throwaway files with unique paths so tests can run in parallel.
enum TemporaryFiles {
    static func uniquePath(extension fileExtension: String = "sql") -> String {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("\(UUID().uuidString).\(fileExtension)")
            .path
    }

    /// Creates a plain (non-SQLite) file and returns its path.
    static func makeFile(content: String = "") throws -> String {
        let path = uniquePath(extension: "txt")
        guard FileManager.default.createFile(atPath: path, contents: Data(content.utf8)) else {
            throw CodableSQLError.failedToOpen
        }
        return path
    }

    /// Creates an empty SQLite database and returns its path.
    static func makeDatabase() async throws -> String {
        let path = uniquePath()
        _ = try await SQLDocument(newfile: path)
        return path
    }

    static func remove(_ paths: String...) {
        for path in paths {
            try? FileManager.default.removeItem(atPath: path)
        }
    }
}

extension CodableSQLError {
    var isSQLiteError: Bool {
        if case .sqliteError = self { return true }
        return false
    }

    var isStatementError: Bool {
        if case .sqliteStatementError = self { return true }
        return false
    }

    var isBindingError: Bool {
        if case .sqliteBindingError = self { return true }
        return false
    }
}
