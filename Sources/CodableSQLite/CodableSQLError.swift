import Foundation

// Swift 6: Errors must be Sendable
public enum CodableSQLError: Error, Sendable, Equatable {
    case sqliteError(String)
    case sqliteStatementError(String)
    case sqliteBindingError(String)
    case fileNotFound
    case decodeFailure
    case failedToOpen
    case invalidFile
}
