import XCTest
@testable import Coastal

final class PhotoStoreTests: XCTestCase {
    private func tempStore() -> PhotoStore {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        return PhotoStore(directory: dir)
    }

    func testSaveReturnsJPEGFilenameAndPersists() throws {
        let store = tempStore()
        let data = Data([0xFF, 0xD8, 0xFF, 0xE0])  // arbitrary bytes
        let filename = try store.save(data)
        XCTAssertTrue(filename.hasSuffix(".jpg"))
        XCTAssertEqual(store.data(named: filename), data)
    }

    func testDataForMissingNameIsNil() {
        let store = tempStore()
        XCTAssertNil(store.data(named: "nope.jpg"))
    }

    func testDeleteRemovesFile() throws {
        let store = tempStore()
        let filename = try store.save(Data([0x01]))
        store.delete(named: filename)
        XCTAssertNil(store.data(named: filename))
    }
}
