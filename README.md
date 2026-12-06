# CodableSQLite

A small, dependency-free Swift interface to SQLite. It is designed around converting the result of an SQLite query into Codable-compatible, JSON-serializable values.

- Built on the system `SQLite3` library, with no third-party dependencies
- Swift 6 language mode, using `async`/`await` and actors for thread safety
- Parameter binding for integers, floating-point numbers, strings, and optionals
- Query results as `[[String: any Codable & Sendable]]`, or directly as JSON `Data`
- A document manager that caches one `SQLDocument` per file path

## Requirements

| Platform | Minimum version |
| --- | --- |
| macOS | 13 |
| iOS | 16 |
| tvOS | 16 |
| watchOS | 9 |
| visionOS | 1 |

Swift 6.0 or later (Xcode 16+).

## Installation

### Swift Package Manager

Add the package to your `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/paleoterra/CodableSQLite.git", branch: "master")
],
targets: [
    .target(name: "MyTarget", dependencies: ["CodableSQLite"])
]
```

Or in Xcode: **File ▸ Add Package Dependencies…** and enter the repository URL.

## Usage

### Opening a database

`SQLDocument` is an actor that wraps a single SQLite file.

```swift
import CodableSQLite

// Open an existing database (an empty file is also accepted).
let document = try await SQLDocument(path: "/path/to/db.sqlite")

// Create a new database. If the file already exists, it is validated instead.
let newDocument = try await SQLDocument(newfile: "/path/to/new.sqlite")
```

Both initializers throw `CodableSQLError.invalidFile` if the file is not an SQLite database.

### Running queries

Use `Query` for statements without parameters. Queries are read-only unless you pass `mutable: true`.

```swift
let create = Query(
    sql: "CREATE TABLE IF NOT EXISTS people (id INTEGER PRIMARY KEY, name TEXT, score REAL)",
    mutable: true
)
_ = try await document.executeQuery(query: create)
```

Use `QueryWithBinding` to bind values to `?` placeholders. Always bind values instead of interpolating them into the SQL string.

```swift
let insert = QueryWithBinding(
    sql: "INSERT INTO people (name, score) VALUES (?, ?)",
    mutable: true,
    bindings: ["Ada", 99.5]
)
_ = try await document.executeQuery(query: insert)

let select = QueryWithBinding(
    sql: "SELECT * FROM people WHERE name = ?",
    bindings: ["Ada"]
)
let rows = try await document.executeQuery(query: select)
// [["id": 1, "name": "Ada", "score": 99.5]]
```

> Each query runs a single SQL statement. If you pass several statements separated by `;`, SQLite runs only the first. SQL containing no statement (an empty string or only a comment) throws `CodableSQLError.sqliteStatementError`.

### Getting JSON

`executeDataQuery(query:)` returns the result as pretty-printed JSON `Data`, ready to decode into your own `Codable` types:

```swift
struct Person: Codable {
    var id: Int
    var name: String
    var score: Double
}

let data = try await document.executeDataQuery(query: select)
let people = try JSONDecoder().decode([Person].self, from: data)
```

### Managing multiple documents

`CodableSqliteDocumentManager` is an actor that returns the same `SQLDocument` for the same path.

```swift
let manager = CodableSqliteDocumentManager()

let existing = try await manager.document(for: "/path/to/db.sqlite")  // throws .fileNotFound if missing
let created = try await manager.newDocument(at: "/path/to/other.sqlite")
```

### Supported binding types

`Int`, `Int16`, `Int32`, `Int64`, `UInt`, `UInt16`, `UInt32`, `UInt64`, `Float`, `Double`, `CGFloat`, `String`, and `Optional` of any of these (`nil` binds as `NULL`). To bind your own type, conform it to `Bindable`.

### Result type mapping

| SQLite column type | Swift value in the result |
| --- | --- |
| `INTEGER` | `Int64` |
| `REAL` | `Double` |
| `TEXT` | `String` |
| `BLOB` | `String` (base64-encoded) |
| `NULL` | The key is omitted from the row |

### Errors

Failures are reported as `CodableSQLError`: `sqliteError`, `sqliteStatementError`, `sqliteBindingError`, `fileNotFound`, `decodeFailure`, `failedToOpen`, and `invalidFile`.

## Deprecated

The `CodableSQLite` actor and the `CodableSQLiteAPI` protocol are deprecated in favor of `SQLDocument`, which supports everything they do plus writes. They will be removed in the next major version.

## Concurrency

`SQLDocument` and `CodableSqliteDocumentManager` are actors, and all query, binding, and error types are `Sendable`. Each query opens its own connection to the database file and closes it when the query finishes.

## Testing

Tests use [Swift Testing](https://developer.apple.com/documentation/testing/):

```sh
swift test
```

## Privacy

CodableSQLite does not collect data, track users, or use any required-reason APIs. A `PrivacyInfo.xcprivacy` manifest declaring this is bundled with the package.

## Contributing

Issues and pull requests are welcome. Please run `swift test` before submitting a change.

## License

Released under the [MIT License](LICENSE).

## Contact

Thomas L. Moore, <tmoore@paleoterra.com>
