import Foundation

// Swift 6: Make class final and Sendable since it's immutable and crosses actor boundaries
#if swift(>=6.0)
public final class QueryWithBinding: QueryProtocol, QueryBindable, @unchecked Sendable {
    public let sql: String
    public let mutable: Bool
    public let bindings: [Bindable]

    public init(sql: String, mutable: Bool = false, bindings: [Bindable]) {
        self.sql = sql
        self.mutable = mutable
        self.bindings = bindings
    }

//    public init(insertInto tableName: String, tableRecord: Codable) throws {
//        var workingSql = "INSERT INTO \(tableName) "
//        let json = try JSONEncoder().encode(tableRecord)
//        let dictionary = try JSONSerialization.jsonObject(with: json)
//
//
//    }
}
#else
public final class QueryWithBinding: QueryProtocol, QueryBindable {
    public let sql: String
    public let mutable: Bool
    public let bindings: [Bindable]

    public init(sql: String, mutable: Bool = false, bindings: [Bindable]) {
        self.sql = sql
        self.mutable = mutable
        self.bindings = bindings
    }

//    public init(insertInto tableName: String, tableRecord: Codable) throws {
//        var workingSql = "INSERT INTO \(tableName) "
//        let json = try JSONEncoder().encode(tableRecord)
//        let dictionary = try JSONSerialization.jsonObject(with: json)
//
//
//    }
}
#endif
