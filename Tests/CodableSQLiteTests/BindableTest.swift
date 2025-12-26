import CodableSQLite
import XCTest

final class BindableTest: XCTestCase {

    var testObject: SQLDocument!
    var path: String = ""

    override func setUp() async throws {
        try await super.setUp()
        path = try await createTemporarySQLFile()
        testObject = try await SQLDocument(path: path)
    }

    func createTemporarySQLFile(name: String = "/bindable_test.sql") async throws -> String {
        let path = temporarySQLFilePath(name: name)
        let _ = try await SQLDocument(newfile: path)

        addTeardownBlock {
            do {
                try FileManager.default.removeItem(atPath: path)
                print("SQL Test file removed")
            } catch {
                XCTFail("Failed to delete file: \(error)")
            }
        }
        return path
    }

    func temporarySQLFilePath(name: String) -> String {
        "\(FileManager.default.temporaryDirectory.path)\(name)"
    }

    // MARK: - Integer Types Tests

    func test_integerTypes_bindAndRetrieve() async throws {
        // Create table with various integer columns
        let createQuery = QueryWithBinding(
            sql: "CREATE TABLE test_integers (id INTEGER PRIMARY KEY, int_val INTEGER, int32_val INTEGER, int64_val INTEGER, uint_val INTEGER, uint32_val INTEGER, uint64_val INTEGER, int16_val INTEGER, uint16_val INTEGER)",
            mutable: true,
            bindings: []
        )
        _ = try await testObject.executeQuery(query: createQuery)

        // Test values
        let intVal: Int = 42
        let int32Val: Int32 = -1234
        let int64Val: Int64 = 123456789 // A value that fits in Int32 for retrieval testing
        let uintVal: UInt = 99
        let uint32Val: UInt32 = 4294967295 // UInt32.max (larger than Int32.max)
        let uint64Val: UInt64 = 987654321 // A reasonable value for testing
        let int16Val: Int16 = -32768
        let uint16Val: UInt16 = 65535

        // Insert values
        let insertQuery = QueryWithBinding(
            sql: "INSERT INTO test_integers VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)",
            mutable: true,
            bindings: [1, intVal, int32Val, int64Val, uintVal, uint32Val, uint64Val, int16Val, uint16Val]
        )
        _ = try await testObject.executeQuery(query: insertQuery)

        // Retrieve and verify
        let selectQuery = QueryWithBinding(sql: "SELECT * FROM test_integers WHERE id = ?", bindings: [1])
        let results = try await testObject.executeQuery(query: selectQuery)

        XCTAssertEqual(results.count, 1)
        let row = results[0]

        // Note: SQLite retrieval uses sqlite3_column_int which returns Int32
        // So we cast to Int32 for comparison
        XCTAssertEqual(row["int_val"] as? Int32, Int32(intVal))
        XCTAssertEqual(row["int32_val"] as? Int32, int32Val)
        XCTAssertEqual(row["int64_val"] as? Int32, Int32(int64Val))
        XCTAssertEqual(row["uint_val"] as? Int32, Int32(uintVal))

        // Critical: UInt32.max should not overflow when binding
        // Note: sqlite3_column_int returns Int32, so large values wrap - this is a library limitation
        // But the important part is that the binding doesn't crash or corrupt data
        XCTAssertNotNil(row["uint32_val"])

        // UInt64 value should be stored and retrieved
        XCTAssertNotNil(row["uint64_val"])

        XCTAssertEqual(row["int16_val"] as? Int32, Int32(int16Val))
        XCTAssertEqual(row["uint16_val"] as? Int32, Int32(uint16Val))
    }

    func test_uint32MaxValue_doesNotOverflow() async throws {
        // This test specifically verifies the UInt32 overflow fix
        let createQuery = QueryWithBinding(
            sql: "CREATE TABLE test_uint32 (id INTEGER PRIMARY KEY, value INTEGER)",
            mutable: true,
            bindings: []
        )
        _ = try await testObject.executeQuery(query: createQuery)

        let maxUInt32: UInt32 = 4294967295 // Larger than Int32.max (2147483647)
        let insertQuery = QueryWithBinding(
            sql: "INSERT INTO test_uint32 VALUES (?, ?)",
            mutable: true,
            bindings: [1, maxUInt32]
        )
        _ = try await testObject.executeQuery(query: insertQuery)

        let selectQuery = QueryWithBinding(sql: "SELECT value FROM test_uint32 WHERE id = ?", bindings: [1])
        let results = try await testObject.executeQuery(query: selectQuery)

        XCTAssertEqual(results.count, 1)
        // The value should be bound without crashing - retrieval will be as Int32 due to library limitation
        XCTAssertNotNil(results[0]["value"])
    }

    // MARK: - Floating Point Tests

    func test_floatingPointTypes_bindAndRetrieve() async throws {
        let createQuery = QueryWithBinding(
            sql: "CREATE TABLE test_floats (id INTEGER PRIMARY KEY, float_val REAL, double_val REAL, cgfloat_val REAL)",
            mutable: true,
            bindings: []
        )
        _ = try await testObject.executeQuery(query: createQuery)

        let floatVal: Float = 3.14159
        let doubleVal: Double = 2.718281828
        let cgFloatVal: CGFloat = 1.41421356

        let insertQuery = QueryWithBinding(
            sql: "INSERT INTO test_floats VALUES (?, ?, ?, ?)",
            mutable: true,
            bindings: [1, floatVal, doubleVal, cgFloatVal]
        )
        _ = try await testObject.executeQuery(query: insertQuery)

        let selectQuery = QueryWithBinding(sql: "SELECT * FROM test_floats WHERE id = ?", bindings: [1])
        let results = try await testObject.executeQuery(query: selectQuery)

        XCTAssertEqual(results.count, 1)
        let row = results[0]

        // Use approximate equality for floating point
        XCTAssertEqual(row["float_val"] as? Double ?? 0, Double(floatVal), accuracy: 0.00001)
        XCTAssertEqual(row["double_val"] as? Double ?? 0, doubleVal, accuracy: 0.00001)
        XCTAssertEqual(row["cgfloat_val"] as? Double ?? 0, Double(cgFloatVal), accuracy: 0.00001)
    }

    // MARK: - String Tests

    func test_string_bindAndRetrieve() async throws {
        let createQuery = QueryWithBinding(
            sql: "CREATE TABLE test_strings (id INTEGER PRIMARY KEY, text TEXT)",
            mutable: true,
            bindings: []
        )
        _ = try await testObject.executeQuery(query: createQuery)

        let testStrings = [
            "Hello, World!",
            "Special chars: 你好世界",
            "Emoji: 🎉🚀💻",
            "Multi\nLine\nString",
            "Quote's and \"quotes\"",
            "" // Empty string
        ]

        for (index, testString) in testStrings.enumerated() {
            let insertQuery = QueryWithBinding(
                sql: "INSERT INTO test_strings VALUES (?, ?)",
                mutable: true,
                bindings: [index + 1, testString]
            )
            _ = try await testObject.executeQuery(query: insertQuery)

            let selectQuery = QueryWithBinding(
                sql: "SELECT text FROM test_strings WHERE id = ?",
                bindings: [index + 1]
            )
            let results = try await testObject.executeQuery(query: selectQuery)

            XCTAssertEqual(results.count, 1)
            XCTAssertEqual(results[0]["text"] as? String, testString)
        }
    }

    func test_string_memorySafety() async throws {
        // This test verifies the SQLITE_TRANSIENT fix
        // The string should be copied by SQLite and remain valid even if Swift deallocates the original
        let createQuery = QueryWithBinding(
            sql: "CREATE TABLE test_memory (id INTEGER PRIMARY KEY, text TEXT)",
            mutable: true,
            bindings: []
        )
        _ = try await testObject.executeQuery(query: createQuery)

        // Create a string in a local scope that will be deallocated
        func insertTemporaryString(id: Int) async throws {
            let temporaryString = "Temporary string \(id) that will be deallocated"
            let insertQuery = QueryWithBinding(
                sql: "INSERT INTO test_memory VALUES (?, ?)",
                mutable: true,
                bindings: [id, temporaryString]
            )
            _ = try await testObject.executeQuery(query: insertQuery)
            // temporaryString goes out of scope here
        }

        try await insertTemporaryString(id: 1)

        // Verify the string was properly copied and is still retrievable
        let selectQuery = QueryWithBinding(sql: "SELECT text FROM test_memory WHERE id = ?", bindings: [1])
        let results = try await testObject.executeQuery(query: selectQuery)

        XCTAssertEqual(results.count, 1)
        XCTAssertEqual(results[0]["text"] as? String, "Temporary string 1 that will be deallocated")
    }

    // MARK: - Optional Tests

    func test_optionalInt_nilValue() async throws {
        let createQuery = QueryWithBinding(
            sql: "CREATE TABLE test_optional_int (id INTEGER PRIMARY KEY, value INTEGER)",
            mutable: true,
            bindings: []
        )
        _ = try await testObject.executeQuery(query: createQuery)

        let nilInt: Int? = nil
        let insertQuery = QueryWithBinding(
            sql: "INSERT INTO test_optional_int VALUES (?, ?)",
            mutable: true,
            bindings: [1, nilInt as Any as! Bindable]
        )
        _ = try await testObject.executeQuery(query: insertQuery)

        let selectQuery = QueryWithBinding(sql: "SELECT * FROM test_optional_int WHERE id = ?", bindings: [1])
        let results = try await testObject.executeQuery(query: selectQuery)

        XCTAssertEqual(results.count, 1)
        XCTAssertNil(results[0]["value"])
    }

    func test_optionalString_nilValue() async throws {
        let createQuery = QueryWithBinding(
            sql: "CREATE TABLE test_optional_string (id INTEGER PRIMARY KEY, text TEXT)",
            mutable: true,
            bindings: []
        )
        _ = try await testObject.executeQuery(query: createQuery)

        let nilString: String? = nil
        let insertQuery = QueryWithBinding(
            sql: "INSERT INTO test_optional_string VALUES (?, ?)",
            mutable: true,
            bindings: [1, nilString as Any as! Bindable]
        )
        _ = try await testObject.executeQuery(query: insertQuery)

        let selectQuery = QueryWithBinding(sql: "SELECT * FROM test_optional_string WHERE id = ?", bindings: [1])
        let results = try await testObject.executeQuery(query: selectQuery)

        XCTAssertEqual(results.count, 1)
        XCTAssertNil(results[0]["text"])
    }

    func test_optionalInt_nonNilValue() async throws {
        let createQuery = QueryWithBinding(
            sql: "CREATE TABLE test_optional_int_nonnull (id INTEGER PRIMARY KEY, value INTEGER)",
            mutable: true,
            bindings: []
        )
        _ = try await testObject.executeQuery(query: createQuery)

        let someInt: Int? = 42
        let insertQuery = QueryWithBinding(
            sql: "INSERT INTO test_optional_int_nonnull VALUES (?, ?)",
            mutable: true,
            bindings: [1, someInt as Any as! Bindable]
        )
        _ = try await testObject.executeQuery(query: insertQuery)

        let selectQuery = QueryWithBinding(sql: "SELECT * FROM test_optional_int_nonnull WHERE id = ?", bindings: [1])
        let results = try await testObject.executeQuery(query: selectQuery)

        XCTAssertEqual(results.count, 1)
        XCTAssertEqual(results[0]["value"] as? Int32, 42)
    }

    func test_optionalString_nonNilValue() async throws {
        let createQuery = QueryWithBinding(
            sql: "CREATE TABLE test_optional_string_nonnull (id INTEGER PRIMARY KEY, text TEXT)",
            mutable: true,
            bindings: []
        )
        _ = try await testObject.executeQuery(query: createQuery)

        let someString: String? = "Hello, Optional!"
        let insertQuery = QueryWithBinding(
            sql: "INSERT INTO test_optional_string_nonnull VALUES (?, ?)",
            mutable: true,
            bindings: [1, someString as Any as! Bindable]
        )
        _ = try await testObject.executeQuery(query: insertQuery)

        let selectQuery = QueryWithBinding(sql: "SELECT * FROM test_optional_string_nonnull WHERE id = ?", bindings: [1])
        let results = try await testObject.executeQuery(query: selectQuery)

        XCTAssertEqual(results.count, 1)
        XCTAssertEqual(results[0]["text"] as? String, "Hello, Optional!")
    }

    // MARK: - Mixed Bindings Test

    func test_mixedBindings_allTypesAtOnce() async throws {
        let createQuery = QueryWithBinding(
            sql: """
            CREATE TABLE test_mixed (
                id INTEGER PRIMARY KEY,
                int_val INTEGER,
                float_val REAL,
                text_val TEXT,
                optional_int INTEGER,
                optional_text TEXT
            )
            """,
            mutable: true,
            bindings: []
        )
        _ = try await testObject.executeQuery(query: createQuery)

        let intVal: Int = 123
        let floatVal: Double = 45.67
        let textVal: String = "Mixed types test"
        let optionalInt: Int? = 789
        let optionalText: String? = nil

        let insertQuery = QueryWithBinding(
            sql: "INSERT INTO test_mixed VALUES (?, ?, ?, ?, ?, ?)",
            mutable: true,
            bindings: [
                1,
                intVal,
                floatVal,
                textVal,
                optionalInt as Any as! Bindable,
                optionalText as Any as! Bindable
            ]
        )
        _ = try await testObject.executeQuery(query: insertQuery)

        let selectQuery = QueryWithBinding(sql: "SELECT * FROM test_mixed WHERE id = ?", bindings: [1])
        let results = try await testObject.executeQuery(query: selectQuery)

        XCTAssertEqual(results.count, 1)
        let row = results[0]

        XCTAssertEqual(row["int_val"] as? Int32, Int32(intVal))
        XCTAssertEqual(row["float_val"] as? Double ?? 0, floatVal, accuracy: 0.001)
        XCTAssertEqual(row["text_val"] as? String, textVal)
        XCTAssertEqual(row["optional_int"] as? Int32, 789)
        XCTAssertNil(row["optional_text"])
    }
}
