import XCTest
@testable import Reports

final class ReportsTests: XCTestCase {
    var folder = FileManager.default.temporaryDirectory

    override func setUpWithError() throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try "42".write(to: folder.appendingPathComponent("may.txt"), atomically: true, encoding: .utf8)
    }

    func testReads() throws { XCTAssertEqual(try Reports(folder: folder).read(" may.txt "), "42") }
    func testMissing() { XCTAssertThrowsError(try Reports(folder: folder).read("june.txt")) }
    func testTitle() { XCTAssertEqual(Reports(folder: folder).title("may.txt"), "May") }
}
