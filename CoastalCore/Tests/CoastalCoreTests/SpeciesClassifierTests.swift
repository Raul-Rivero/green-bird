import XCTest
@testable import CoastalCore

final class SpeciesClassifierTests: XCTestCase {
    func testNoopClassifierReturnsNoCandidates() async {
        let classifier = NoopSpeciesClassifier()
        let candidates = await classifier.classify(imageData: Data())
        XCTAssertTrue(candidates.isEmpty)
    }

    func testCandidateStoresSpeciesAndConfidence() {
        let candidate = SpeciesCandidate(speciesID: "loggerhead", confidence: 0.92)
        XCTAssertEqual(candidate.speciesID, "loggerhead")
        XCTAssertEqual(candidate.confidence, 0.92, accuracy: 0.0001)
    }
}
