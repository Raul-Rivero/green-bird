import XCTest
import CoastalCore
@testable import CoastalSupabase

final class RowMappingTests: XCTestCase {
    func testSpeciesRoundTrip() throws {
        let s = Species(id: "manatee", commonName: "Manatee", scientificName: "Trichechus",
                        category: .manatee, protectedStatus: .endangered,
                        traits: ["grey"], referencePhotoNames: ["m1"], protocolIDs: ["manatee-unknown"])
        let row = SpeciesRow(from: s)
        XCTAssertEqual(row.id, "manatee")
        XCTAssertEqual(row.category, "manatee")
        XCTAssertEqual(try row.toValue(), s)
    }

    func testProtocolRowMapsEnumsByRawValue() throws {
        let p = ResponseProtocol(id: "manatee-injured", speciesID: "manatee", condition: .injured,
                                 urgency: .urgent, dos: ["a"], donts: ["b"],
                                 contactName: "FWC", contactPhone: "888-404-3922")
        let row = ProtocolRow(from: p)
        XCTAssertEqual(row.condition, "injured")
        XCTAssertEqual(row.urgency, "urgent")
        XCTAssertEqual(try row.toValue(), p)
    }

    func testProfileRowDropsIsAdmin() throws {
        let row = ProfileRow(id: UUID(), displayName: "Maria", email: "m@x.org",
                             organizationName: "SFCW", role: "volunteer", isAdmin: true)
        let profile = try row.toValue()
        XCTAssertEqual(profile.displayName, "Maria")
        XCTAssertEqual(profile.role, .volunteer)
    }

    func testTaskRowDecodesAssignee() throws {
        let uid = UUID()
        let row = TaskRow(id: UUID(), title: "Nest survey", detail: "walk dune",
                          dueDate: Date(timeIntervalSince1970: 1000), locationName: "Crandon",
                          latitude: 25.7, longitude: -80.1, kind: "nestSurvey",
                          status: "pending", assignedToUserID: uid)
        let task = try row.toValue()
        XCTAssertEqual(task.assignedToUserID, uid)
        XCTAssertEqual(task.kind, .nestSurvey)
    }

    func testSightingRowFromValueUsesStoragePaths() {
        let id = UUID()
        let s = Sighting(id: id, speciesID: "manatee", condition: .injured, notes: "n",
                         latitude: 1, longitude: 2, timestamp: Date(timeIntervalSince1970: 5),
                         photoFilenames: ["a.jpg"], shownProtocolID: "manatee-injured",
                         syncStatus: .pending)
        let row = SightingRow(from: s, reporterUserID: id, photoPaths: ["\(id)/\(id)/a.jpg"])
        XCTAssertEqual(row.id, id)
        XCTAssertEqual(row.reporterUserID, id)
        XCTAssertEqual(row.photoPaths, ["\(id)/\(id)/a.jpg"])
        XCTAssertEqual(row.condition, "injured")
    }
}
