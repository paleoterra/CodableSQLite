# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [2.0.0] - 2026-12-06

### Breaking changes

- `INTEGER` columns are now returned as `Int64` instead of `Int32`. Code that casts a row value with `as? Int32` must switch to `as? Int64`.
- Query results are now typed `[[String: any Codable & Sendable]]` instead of `[[String: Codable]]`. Values still convert to `Codable`, but code that names the old type explicitly may need updating.
- The package now requires Swift 6.0 (swift-tools-version 6.0) and builds in Swift 6 language mode.
- Minimum platform versions are now macOS 13, iOS 16, tvOS 16, watchOS 9 and visionOS 1 (previously macOS 11 and iOS 14).
- Removed the unused `MutableSQLType` protocol.

### Deprecated

- The `CodableSQLite` actor and the `CodableSQLiteAPI` protocol are deprecated in favor of `SQLDocument`. They will be removed in the next major version.

### Added

- `PrivacyInfo.xcprivacy` privacy manifest, bundled with the package. It declares no tracking, no collected data and no required-reason API usage.
- MIT `LICENSE`.
- `CodableSQLError` now conforms to `Equatable`.
- tvOS, watchOS and visionOS platform support.
- Expanded README covering installation, usage, type mapping, errors and concurrency.

### Fixed

- Integer values outside the `Int32` range were truncated when read. They are now read as 64-bit values.
- `CodableSqliteDocumentManager` could return different `SQLDocument` instances for the same path when called concurrently. Concurrent requests now share a single open, and a failed open is not cached, so a later call can retry.
- `SQLDocument` could close its database connection twice when a statement failed, which is undefined behavior in SQLite.
- The deprecated `CodableSQLite` actor leaked its statement and connection when a bind or step error occurred.
- Replaced the deprecated `String(validatingUTF8:)` with `String(validatingCString:)`.
- Corrected the typo in the logging subsystem identifier, which is now `com.paleoterra.codablesqlite`.

### Changed

- Tests migrated from XCTest to Swift Testing, with unique temporary files per test so they can run in parallel. The suite grew from 22 to 63 tests, covering error paths, concurrency, JSON output, BLOB and NULL handling, and the document manager.
- Removed the `#if swift(>=6.0)` conditional compilation, the obsolete `LinuxMain.swift` and `XCTestManifests.swift`, and the `SWIFT6_MIGRATION.md` document.
- `.gitignore` updated, and now ignores `logs/`.
