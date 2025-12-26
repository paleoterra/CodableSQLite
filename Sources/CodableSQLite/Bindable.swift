import Foundation
import SQLite3

// Swift 6: Bindable must be Sendable since it crosses actor boundaries
#if swift(>=6.0)
public protocol Bindable: Sendable {
    func bind(statement: OpaquePointer, index: Int32) -> Int32
}
#else
public protocol Bindable {
    func bind(statement: OpaquePointer, index: Int32) -> Int32
}
#endif

extension Bindable where Self: BinaryInteger {
    public func bind(statement: OpaquePointer, index: Int32) -> Int32 {
        let size = MemoryLayout<Self>.size
        // Use 64-bit binding for: 8-byte types OR unsigned 4-byte types (to avoid overflow)
        if size == 8 || (Self.isSigned == false && size == 4) {
            return sqlite3_bind_int64(statement, index, sqlite3_int64(self))
        } else {
            return sqlite3_bind_int(statement, index, Int32(self))
        }
    }
}

extension Int: Bindable {}
extension Int32: Bindable {}
extension Int64: Bindable {}
extension UInt: Bindable {}
extension UInt32: Bindable {}
extension UInt64: Bindable {}
extension Int16: Bindable {}
extension UInt16: Bindable {}

extension Bindable where Self: BinaryFloatingPoint {
    public func bind(statement: OpaquePointer, index: Int32) -> Int32 {
        sqlite3_bind_double(statement, index, Double(self))
    }
}

extension Float: Bindable {}
extension Double: Bindable {}
extension CGFloat: Bindable {}

extension String: Bindable {
    public func bind(statement: OpaquePointer, index: Int32) -> Int32 {
        // Use SQLITE_TRANSIENT to tell SQLite to make its own copy of the string
        let SQLITE_TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
        return sqlite3_bind_text(statement,
                                 index,
                                 (self as NSString).utf8String,
                                 -1,
                                 SQLITE_TRANSIENT)
    }
}

extension Optional: Bindable where Wrapped: Bindable {
    public func bind(statement: OpaquePointer, index: Int32) -> Int32 {
        self?.bind(statement: statement, index: index) ?? sqlite3_bind_null(statement, index)
    }
}
