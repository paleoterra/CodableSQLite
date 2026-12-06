import Foundation

final class MockFileManager: FileManager, @unchecked Sendable {

    var fileExistsAtPathOverrideValue: Bool?
    override func fileExists(atPath path: String) -> Bool {
        if let returnValue = fileExistsAtPathOverrideValue {
            return returnValue
        }
        return super.fileExists(atPath: path)
    }
}
