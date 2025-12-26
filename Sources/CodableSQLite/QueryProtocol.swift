//
//  QueryProtocol.swift
//  devoniandatabase
//
//  Created by Thomas L Moore on 10/12/18.
//

import Foundation

// Swift 6: Protocols must be Sendable since they cross actor boundaries
#if swift(>=6.0)
public protocol QueryProtocol: Sendable {
    var sql: String { get }
    var mutable: Bool { get }
}

public protocol QueryBindable: Sendable {
    var bindings: [Bindable] { get }
}

public protocol QueryMultiBindable: Sendable {
    var bindings: [[Bindable]] { get }
}
#else
public protocol QueryProtocol {
    var sql: String { get }
    var mutable: Bool { get }
}

public protocol QueryBindable {
    var bindings: [Bindable] { get }
}

public protocol QueryMultiBindable {
    var bindings: [[Bindable]] { get }
}
#endif
