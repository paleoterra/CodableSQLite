import Foundation

// Swift 6: Errors must be Sendable
#if swift(>=6.0)
public enum CodableSQLError: Error, Sendable {
    case sqliteError(String)
    case sqliteStatementError(String)
    case sqliteBindingError(String)
    case fileNotFound
    case decodeFailure
    case failedToOpen
    case invalidFile
}
#else
public enum CodableSQLError: Error {
    case sqliteError(String)
    case sqliteStatementError(String)
    case sqliteBindingError(String)
    case fileNotFound
    case decodeFailure
    case failedToOpen
    case invalidFile
}
#endif
