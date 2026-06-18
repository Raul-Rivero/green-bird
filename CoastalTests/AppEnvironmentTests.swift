import XCTest
import SwiftUI
import CoastalCore
@testable import Coastal

final class AppEnvironmentTests: XCTestCase {
    func testDefaultAuthProviderIsStub() {
        let values = EnvironmentValues()
        XCTAssertTrue(values.authProvider is StubAuthProvider)
    }

    func testDefaultProfileProviderIsStub() {
        let values = EnvironmentValues()
        XCTAssertTrue(values.profileProvider is StubProfileProvider)
    }

    func testDefaultContentBundleLoadsBundledSpecies() {
        let values = EnvironmentValues()
        XCTAssertFalse(values.contentBundle.species.isEmpty)
    }

    func testDefaultSightingUploaderIsLocal() {
        let values = EnvironmentValues()
        XCTAssertTrue(values.sightingUploader is LocalSightingUploader)
    }

    func testDefaultSpeciesClassifierIsNoop() {
        let values = EnvironmentValues()
        XCTAssertTrue(values.speciesClassifier is NoopSpeciesClassifier)
    }
}
