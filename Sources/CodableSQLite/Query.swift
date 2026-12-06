import Foundation

// Swift 6: Make class final and Sendable since it's immutable and crosses actor boundaries
public final class Query: QueryProtocol, @unchecked Sendable {
    public let sql: String
    public let mutable: Bool

    public init(sql: String, mutable: Bool = false) {
        self.sql = sql
        self.mutable = mutable
    }
}
