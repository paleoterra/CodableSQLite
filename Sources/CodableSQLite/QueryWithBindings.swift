import Foundation

public final class QueryWithBinding: QueryProtocol, QueryBindable, @unchecked Sendable {
    public let sql: String
    public let mutable: Bool
    public let bindings: [Bindable]

    public init(sql: String, mutable: Bool = false, bindings: [Bindable]) {
        self.sql = sql
        self.mutable = mutable
        self.bindings = bindings
    }
}
