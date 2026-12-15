import XCTest
@testable import CoastalCore

/// A condition without its own protocol silently shows the calmer "unknown"
/// text, so these emergencies must always have an urgent protocol of their own.
final class EmergencyContentTests: XCTestCase {
    func testEmergenciesNeverFallBackToGeneralAdvice() throws {
        let bundle = try ContentBundle.loadBundled()
        let selector = ProtocolSelector(protocols: bundle.protocols)
        let animals = bundle.species.filter {
            $0.category == .turtle || $0.category == .manatee
                || ["bottlenose-dolphin", "smalltooth-sawfish"].contains($0.id)
        }
        XCTAssertEqual(animals.count, 6)
        for animal in animals {
            for condition in [Condition.injured, .stranded, .entangled, .dead] {
                let result = selector.select(speciesID: animal.id, condition: condition)
                XCTAssertEqual(result?.condition, condition, "\(animal.id) \(condition)")
                XCTAssertEqual(result?.urgency, .urgent, "\(animal.id) \(condition)")
            }
        }
    }
}
