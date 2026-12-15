import XCTest
import UIKit
import CoastalCore
@testable import Coastal

final class ReferencePhotoTests: XCTestCase {
    private func photoNames() throws -> [String] {
        try ContentBundle.loadBundled().species.flatMap(\.referencePhotoNames)
    }

    func testEverySpeciesHasABundledPhoto() throws {
        for species in try ContentBundle.loadBundled().species {
            let name = try XCTUnwrap(species.referencePhotoNames.first, species.id)
            XCTAssertNotNil(UIImage(named: name), name)
        }
    }

    func testEveryPhotoIsCredited() throws {
        XCTAssertEqual(Set(PhotoCredit.all.map(\.photoName)), Set(try photoNames()))
    }
}
