//
//  QueryProtocol.swift
//  devoniandatabase
//
//  Created by Thomas L Moore on 10/12/18.
//

import Foundation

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
