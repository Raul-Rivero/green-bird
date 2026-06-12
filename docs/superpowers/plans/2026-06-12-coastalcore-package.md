# CoastalCore Package Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build `CoastalCore`, a pure-Swift package containing the entire offline domain layer of the South Florida coastal field assistant — data models, bundled species/protocol content with validation, protocol-selection logic, and an offline sync-queue state machine — fully unit-tested with `swift test`.

**Architecture:** A platform-agnostic Swift Package with no UI or Apple-framework dependencies, so it builds and tests under Command Line Tools alone (no Xcode/simulator). The iOS app (Plan 2) and the Phase-2 Core ML classifier consume this package; nothing in here imports SwiftUI, SwiftData, CoreLocation, or Supabase. Content (species + protocols) ships as bundled JSON resources loaded via `Bundle.module`. The sync queue is an `actor` that takes an injectable `SightingUploader`, so it is testable with a mock and has no real network dependency.

**Tech Stack:** Swift 5.10, SwiftPM, XCTest. No third-party dependencies.

---

## File Structure

```
CoastalCore/
  Package.swift
  Sources/CoastalCore/
    Models/
      Enums.swift              # SpeciesCategory, ProtectedStatus, Condition, UrgencyLevel, SyncStatus
      Species.swift            # Species value type
      ResponseProtocol.swift   # ResponseProtocol value type (expert guidance)
      Sighting.swift           # Sighting value type (volunteer-created)
    Content/
      ContentBundle.swift      # Loads + holds species/protocols, lookup helpers
      ContentValidator.swift   # Validates referential integrity + safety rules
    Logic/
      ProtocolSelector.swift   # (speciesID, condition) -> ResponseProtocol?
    Sync/
      SightingUploader.swift   # Upload interface (protocol)
      SyncQueue.swift          # Offline queue state machine (actor)
    Resources/
      species.json             # Seed South Florida species
      protocols.json           # Seed expert protocols
  Tests/CoastalCoreTests/
    ModelsTests.swift
    ContentBundleTests.swift
    ContentValidatorTests.swift
    ProtocolSelectorTests.swift
    SyncQueueTests.swift
    IntegrationTests.swift
```

Each file has one responsibility. Models are inert value types. Content loads and checks data. Logic is the pure protocol-selection rule. Sync is the offline state machine. Tests mirror sources one-to-one.

---

### Task 1: Package scaffolding

**Files:**
- Create: `CoastalCore/Package.swift`
- Create: `CoastalCore/Sources/CoastalCore/CoastalCore.swift`
- Test: `CoastalCore/Tests/CoastalCoreTests/ModelsTests.swift`

- [ ] **Step 1: Create `Package.swift`**

```swift
// swift-tools-version:5.10
import PackageDescription

let package = Package(
    name: "CoastalCore",
    platforms: [.macOS(.v12), .iOS(.v16)],
    products: [
        .library(name: "CoastalCore", targets: ["CoastalCore"])
    ],
    targets: [
        .target(
            name: "CoastalCore",
            resources: [.process("Resources")]
        ),
        .testTarget(
            name: "CoastalCoreTests",
            dependencies: ["CoastalCore"]
        )
    ]
)
```

- [ ] **Step 2: Create a placeholder source so the target compiles**

`CoastalCore/Sources/CoastalCore/CoastalCore.swift`:

```swift
/// Marker for the CoastalCore module. Real types live in their own files.
public enum CoastalCore {
    public static let schemaVersion = 1
}
```

- [ ] **Step 3: Create a temporary smoke test**

`CoastalCore/Tests/CoastalCoreTests/ModelsTests.swift`:

```swift
import XCTest
@testable import CoastalCore

final class ModelsTests: XCTestCase {
    func test_schemaVersion_isOne() {
        XCTAssertEqual(CoastalCore.schemaVersion, 1)
    }
}
```

- [ ] **Step 4: Run the test to verify the toolchain works**

Run: `cd CoastalCore && swift test`
Expected: PASS — `Test Suite 'All tests' passed`, 1 test run.

- [ ] **Step 5: Commit**

```bash
git add CoastalCore
git commit -m "chore: scaffold CoastalCore swift package"
```

---

### Task 2: Enums

**Files:**
- Create: `CoastalCore/Sources/CoastalCore/Models/Enums.swift`
- Modify: `CoastalCore/Tests/CoastalCoreTests/ModelsTests.swift`

- [ ] **Step 1: Add failing tests for the enums**

Replace the body of `ModelsTests.swift` with:

```swift
import XCTest
@testable import CoastalCore

final class ModelsTests: XCTestCase {
    func test_schemaVersion_isOne() {
        XCTAssertEqual(CoastalCore.schemaVersion, 1)
    }

    func test_speciesCategory_isCaseIterableAndCodable() throws {
        XCTAssertTrue(SpeciesCategory.allCases.contains(.turtle))
        let data = try JSONEncoder().encode(SpeciesCategory.coral)
        XCTAssertEqual(String(data: data, encoding: .utf8), "\"coral\"")
    }

    func test_condition_decodesFromRawString() throws {
        let decoded = try JSONDecoder().decode(Condition.self, from: Data("\"stranded\"".utf8))
        XCTAssertEqual(decoded, .stranded)
    }

    func test_urgencyLevel_hasThreeLevels() {
        XCTAssertEqual(Set([UrgencyLevel.info, .caution, .urgent]).count, 3)
    }

    func test_syncStatus_defaultsCoverLifecycle() {
        XCTAssertEqual(SyncStatus.pending.rawValue, "pending")
        XCTAssertEqual(SyncStatus.synced.rawValue, "synced")
    }
}
```

- [ ] **Step 2: Run to verify it fails**

Run: `cd CoastalCore && swift test`
Expected: FAIL — `cannot find 'SpeciesCategory' in scope` (and similar for the other enums).

- [ ] **Step 3: Create the enums**

`CoastalCore/Sources/CoastalCore/Models/Enums.swift`:

```swift
import Foundation

/// Broad grouping used for field-guide filtering.
public enum SpeciesCategory: String, Codable, CaseIterable, Sendable {
    case turtle, manatee, coral, fish, invasive, bird, plant, jellyfish, ray, other
}

/// Conservation / legal status, drives urgency framing in the UI.
public enum ProtectedStatus: String, Codable, Sendable {
    case protected, endangered, invasive, common
}

/// The volunteer-assessed situation; also the key a protocol is matched on.
public enum Condition: String, Codable, CaseIterable, Sendable {
    case healthy, injured, stranded, nesting, bleached, dead, entangled, unknown
}

/// How quickly the volunteer must act.
public enum UrgencyLevel: String, Codable, Sendable {
    case info     // log only, no intervention
    case caution  // do not disturb, observe/monitor
    case urgent   // contact hotline immediately
}

/// Lifecycle of a sighting's upload state.
public enum SyncStatus: String, Codable, Sendable {
    case pending, syncing, synced, failed
}
```

- [ ] **Step 4: Run to verify it passes**

Run: `cd CoastalCore && swift test`
Expected: PASS — all 5 tests in `ModelsTests` pass.

- [ ] **Step 5: Commit**

```bash
git add CoastalCore
git commit -m "feat: add CoastalCore domain enums"
```

---

### Task 3: Value-type models (Species, ResponseProtocol, Sighting)

**Files:**
- Create: `CoastalCore/Sources/CoastalCore/Models/Species.swift`
- Create: `CoastalCore/Sources/CoastalCore/Models/ResponseProtocol.swift`
- Create: `CoastalCore/Sources/CoastalCore/Models/Sighting.swift`
- Modify: `CoastalCore/Tests/CoastalCoreTests/ModelsTests.swift`

- [ ] **Step 1: Add failing tests for the models**

Append these methods inside the `ModelsTests` class (before the closing brace):

```swift
    func test_species_roundTripsThroughJSON() throws {
        let species = Species(
            id: "loggerhead-sea-turtle",
            commonName: "Loggerhead Sea Turtle",
            scientificName: "Caretta caretta",
            category: .turtle,
            protectedStatus: .protected,
            traits: ["large head", "reddish-brown shell"],
            referencePhotoNames: ["loggerhead-1"],
            protocolIDs: ["loggerhead-injured"]
        )
        let data = try JSONEncoder().encode(species)
        let decoded = try JSONDecoder().decode(Species.self, from: data)
        XCTAssertEqual(decoded, species)
    }

    func test_responseProtocol_roundTripsThroughJSON() throws {
        let proto = ResponseProtocol(
            id: "loggerhead-injured",
            speciesID: "loggerhead-sea-turtle",
            condition: .injured,
            urgency: .urgent,
            dos: ["Keep your distance", "Note the location"],
            donts: ["Do not touch", "Do not push it back to sea"],
            contactName: "FWC Wildlife Alert",
            contactPhone: "888-404-3922"
        )
        let data = try JSONEncoder().encode(proto)
        let decoded = try JSONDecoder().decode(ResponseProtocol.self, from: data)
        XCTAssertEqual(decoded, proto)
    }

    func test_sighting_hasSensibleDefaults() {
        let s = Sighting(speciesID: nil, condition: .unknown, notes: "")
        XCTAssertEqual(s.syncStatus, .pending)
        XCTAssertTrue(s.photoFilenames.isEmpty)
        XCTAssertNil(s.latitude)
        XCTAssertNil(s.shownProtocolID)
    }

    func test_sighting_isMutableForAssessment() {
        var s = Sighting(speciesID: nil, condition: .unknown, notes: "")
        s.speciesID = "loggerhead-sea-turtle"
        s.condition = .injured
        s.shownProtocolID = "loggerhead-injured"
        s.syncStatus = .synced
        XCTAssertEqual(s.speciesID, "loggerhead-sea-turtle")
        XCTAssertEqual(s.condition, .injured)
        XCTAssertEqual(s.syncStatus, .synced)
    }
```

- [ ] **Step 2: Run to verify it fails**

Run: `cd CoastalCore && swift test`
Expected: FAIL — `cannot find 'Species' in scope` (and `ResponseProtocol`, `Sighting`).

- [ ] **Step 3: Create `Species`**

`CoastalCore/Sources/CoastalCore/Models/Species.swift`:

```swift
import Foundation

/// A South Florida coastal species the app can recognize and advise on.
/// Bundled, read-only reference data.
public struct Species: Codable, Identifiable, Equatable, Sendable {
    public let id: String
    public let commonName: String
    public let scientificName: String
    public let category: SpeciesCategory
    public let protectedStatus: ProtectedStatus
    /// Short visual cues used for filtering in the field guide.
    public let traits: [String]
    /// Names of bundled reference images (resolved by the app layer).
    public let referencePhotoNames: [String]
    /// IDs of the protocols that apply to this species.
    public let protocolIDs: [String]

    public init(
        id: String,
        commonName: String,
        scientificName: String,
        category: SpeciesCategory,
        protectedStatus: ProtectedStatus,
        traits: [String],
        referencePhotoNames: [String],
        protocolIDs: [String]
    ) {
        self.id = id
        self.commonName = commonName
        self.scientificName = scientificName
        self.category = category
        self.protectedStatus = protectedStatus
        self.traits = traits
        self.referencePhotoNames = referencePhotoNames
        self.protocolIDs = protocolIDs
    }
}
```

- [ ] **Step 4: Create `ResponseProtocol`**

`CoastalCore/Sources/CoastalCore/Models/ResponseProtocol.swift`:

```swift
import Foundation

/// Expert-authored, safety-critical guidance for a species + condition.
/// Never AI-generated. Bundled, read-only.
public struct ResponseProtocol: Codable, Identifiable, Equatable, Sendable {
    public let id: String
    public let speciesID: String
    public let condition: Condition
    public let urgency: UrgencyLevel
    public let dos: [String]
    public let donts: [String]
    public let contactName: String
    public let contactPhone: String

    public init(
        id: String,
        speciesID: String,
        condition: Condition,
        urgency: UrgencyLevel,
        dos: [String],
        donts: [String],
        contactName: String,
        contactPhone: String
    ) {
        self.id = id
        self.speciesID = speciesID
        self.condition = condition
        self.urgency = urgency
        self.dos = dos
        self.donts = donts
        self.contactName = contactName
        self.contactPhone = contactPhone
    }
}
```

- [ ] **Step 5: Create `Sighting`**

`CoastalCore/Sources/CoastalCore/Models/Sighting.swift`:

```swift
import Foundation

/// A volunteer's field report. Created offline; synced when online.
public struct Sighting: Codable, Identifiable, Equatable, Sendable {
    public let id: UUID
    public var speciesID: String?
    public var condition: Condition
    public var notes: String
    public var latitude: Double?
    public var longitude: Double?
    public var timestamp: Date
    /// Filenames of photos stored in the app's local container.
    public var photoFilenames: [String]
    /// The protocol that was shown to the volunteer, for audit.
    public var shownProtocolID: String?
    public var syncStatus: SyncStatus

    public init(
        id: UUID = UUID(),
        speciesID: String?,
        condition: Condition,
        notes: String,
        latitude: Double? = nil,
        longitude: Double? = nil,
        timestamp: Date = Date(),
        photoFilenames: [String] = [],
        shownProtocolID: String? = nil,
        syncStatus: SyncStatus = .pending
    ) {
        self.id = id
        self.speciesID = speciesID
        self.condition = condition
        self.notes = notes
        self.latitude = latitude
        self.longitude = longitude
        self.timestamp = timestamp
        self.photoFilenames = photoFilenames
        self.shownProtocolID = shownProtocolID
        self.syncStatus = syncStatus
    }
}
```

- [ ] **Step 6: Run to verify it passes**

Run: `cd CoastalCore && swift test`
Expected: PASS — all `ModelsTests` pass (9 tests).

- [ ] **Step 7: Commit**

```bash
git add CoastalCore
git commit -m "feat: add Species, ResponseProtocol, and Sighting models"
```

---

### Task 4: Bundled content + ContentBundle loader

**Files:**
- Create: `CoastalCore/Sources/CoastalCore/Resources/species.json`
- Create: `CoastalCore/Sources/CoastalCore/Resources/protocols.json`
- Create: `CoastalCore/Sources/CoastalCore/Content/ContentBundle.swift`
- Test: `CoastalCore/Tests/CoastalCoreTests/ContentBundleTests.swift`

> Note: this seed content is a small, real starter set so tests are meaningful. The non-profit's experts will expand `species.json` / `protocols.json` later (a spec dependency). Contact info uses FWC Wildlife Alert: 888-404-3922.

- [ ] **Step 1: Create `species.json`**

`CoastalCore/Sources/CoastalCore/Resources/species.json`:

```json
[
  {
    "id": "loggerhead-sea-turtle",
    "commonName": "Loggerhead Sea Turtle",
    "scientificName": "Caretta caretta",
    "category": "turtle",
    "protectedStatus": "protected",
    "traits": ["large blocky head", "reddish-brown shell", "two claws per flipper"],
    "referencePhotoNames": ["loggerhead-1"],
    "protocolIDs": ["loggerhead-injured", "loggerhead-nesting", "loggerhead-unknown"]
  },
  {
    "id": "west-indian-manatee",
    "commonName": "West Indian Manatee",
    "scientificName": "Trichechus manatus",
    "category": "manatee",
    "protectedStatus": "endangered",
    "traits": ["large grey body", "paddle-shaped tail", "wrinkled snout"],
    "referencePhotoNames": ["manatee-1"],
    "protocolIDs": ["manatee-injured", "manatee-unknown"]
  },
  {
    "id": "staghorn-coral",
    "commonName": "Staghorn Coral",
    "scientificName": "Acropora cervicornis",
    "category": "coral",
    "protectedStatus": "endangered",
    "traits": ["antler-like branches", "amber to brown color"],
    "referencePhotoNames": ["staghorn-1"],
    "protocolIDs": ["staghorn-bleached", "staghorn-unknown"]
  },
  {
    "id": "red-lionfish",
    "commonName": "Red Lionfish",
    "scientificName": "Pterois volitans",
    "category": "invasive",
    "protectedStatus": "invasive",
    "traits": ["red-white stripes", "fan-like venomous spines"],
    "referencePhotoNames": ["lionfish-1"],
    "protocolIDs": ["lionfish-unknown"]
  }
]
```

- [ ] **Step 2: Create `protocols.json`**

`CoastalCore/Sources/CoastalCore/Resources/protocols.json`:

```json
[
  {
    "id": "loggerhead-injured",
    "speciesID": "loggerhead-sea-turtle",
    "condition": "injured",
    "urgency": "urgent",
    "dos": ["Keep a safe distance", "Note exact location and time", "Stay until help arrives if safe"],
    "donts": ["Do not touch or move the turtle", "Do not push it back into the water", "Do not pour water on it"],
    "contactName": "FWC Wildlife Alert",
    "contactPhone": "888-404-3922"
  },
  {
    "id": "loggerhead-nesting",
    "speciesID": "loggerhead-sea-turtle",
    "condition": "nesting",
    "urgency": "caution",
    "dos": ["Stay well back and quiet", "Turn off white lights and flash"],
    "donts": ["Do not disturb the nest", "Do not shine lights at the turtle"],
    "contactName": "FWC Wildlife Alert",
    "contactPhone": "888-404-3922"
  },
  {
    "id": "loggerhead-unknown",
    "speciesID": "loggerhead-sea-turtle",
    "condition": "unknown",
    "urgency": "caution",
    "dos": ["Observe from a distance", "Log the sighting"],
    "donts": ["Do not approach or touch"],
    "contactName": "FWC Wildlife Alert",
    "contactPhone": "888-404-3922"
  },
  {
    "id": "manatee-injured",
    "speciesID": "west-indian-manatee",
    "condition": "injured",
    "urgency": "urgent",
    "dos": ["Note the location", "Watch for boat traffic in the area"],
    "donts": ["Do not give it food or water", "Do not touch or chase it"],
    "contactName": "FWC Wildlife Alert",
    "contactPhone": "888-404-3922"
  },
  {
    "id": "manatee-unknown",
    "speciesID": "west-indian-manatee",
    "condition": "unknown",
    "urgency": "caution",
    "dos": ["Observe from a distance", "Log the sighting"],
    "donts": ["Do not feed", "Do not give water"],
    "contactName": "FWC Wildlife Alert",
    "contactPhone": "888-404-3922"
  },
  {
    "id": "staghorn-bleached",
    "speciesID": "staghorn-coral",
    "condition": "bleached",
    "urgency": "info",
    "dos": ["Photograph the affected area", "Record depth and location if known"],
    "donts": ["Do not touch or stand on the coral"],
    "contactName": "FWC Wildlife Alert",
    "contactPhone": "888-404-3922"
  },
  {
    "id": "staghorn-unknown",
    "speciesID": "staghorn-coral",
    "condition": "unknown",
    "urgency": "info",
    "dos": ["Photograph the colony", "Log the sighting"],
    "donts": ["Do not touch or collect the coral"],
    "contactName": "FWC Wildlife Alert",
    "contactPhone": "888-404-3922"
  },
  {
    "id": "lionfish-unknown",
    "speciesID": "red-lionfish",
    "condition": "unknown",
    "urgency": "info",
    "dos": ["Log the sighting with location", "Report to support removal efforts"],
    "donts": ["Do not handle with bare hands (venomous spines)"],
    "contactName": "FWC Wildlife Alert",
    "contactPhone": "888-404-3922"
  }
]
```

- [ ] **Step 3: Write failing tests for the loader**

`CoastalCore/Tests/CoastalCoreTests/ContentBundleTests.swift`:

```swift
import XCTest
@testable import CoastalCore

final class ContentBundleTests: XCTestCase {
    func test_loadsBundledContent() throws {
        let bundle = try ContentBundle.loadBundled()
        XCTAssertFalse(bundle.species.isEmpty)
        XCTAssertFalse(bundle.protocols.isEmpty)
    }

    func test_speciesLookupByID() throws {
        let bundle = try ContentBundle.loadBundled()
        let species = bundle.species(withID: "loggerhead-sea-turtle")
        XCTAssertEqual(species?.commonName, "Loggerhead Sea Turtle")
        XCTAssertNil(bundle.species(withID: "does-not-exist"))
    }

    func test_protocolsForSpecies() throws {
        let bundle = try ContentBundle.loadBundled()
        let protos = bundle.protocols(forSpeciesID: "loggerhead-sea-turtle")
        XCTAssertEqual(protos.count, 3)
        XCTAssertTrue(protos.allSatisfy { $0.speciesID == "loggerhead-sea-turtle" })
    }

    func test_speciesInCategory() throws {
        let bundle = try ContentBundle.loadBundled()
        let invasive = bundle.species(inCategory: .invasive)
        XCTAssertEqual(invasive.map(\.id), ["red-lionfish"])
    }
}
```

- [ ] **Step 4: Run to verify it fails**

Run: `cd CoastalCore && swift test --filter ContentBundleTests`
Expected: FAIL — `cannot find 'ContentBundle' in scope`.

- [ ] **Step 5: Create `ContentBundle`**

`CoastalCore/Sources/CoastalCore/Content/ContentBundle.swift`:

```swift
import Foundation

/// Holds the bundled reference content and provides lookups.
public struct ContentBundle: Sendable {
    public let species: [Species]
    public let protocols: [ResponseProtocol]

    public init(species: [Species], protocols: [ResponseProtocol]) {
        self.species = species
        self.protocols = protocols
    }

    /// Loads `species.json` and `protocols.json` from the package resources.
    public static func loadBundled() throws -> ContentBundle {
        let species: [Species] = try decodeResource("species")
        let protocols: [ResponseProtocol] = try decodeResource("protocols")
        return ContentBundle(species: species, protocols: protocols)
    }

    public func species(withID id: String) -> Species? {
        species.first { $0.id == id }
    }

    public func species(inCategory category: SpeciesCategory) -> [Species] {
        species.filter { $0.category == category }
    }

    public func protocols(forSpeciesID id: String) -> [ResponseProtocol] {
        protocols.filter { $0.speciesID == id }
    }

    private static func decodeResource<T: Decodable>(_ name: String) throws -> T {
        guard let url = Bundle.module.url(forResource: name, withExtension: "json") else {
            throw ContentError.resourceMissing(name)
        }
        let data = try Data(contentsOf: url)
        return try JSONDecoder().decode(T.self, from: data)
    }
}

public enum ContentError: Error, Equatable {
    case resourceMissing(String)
}
```

- [ ] **Step 6: Run to verify it passes**

Run: `cd CoastalCore && swift test --filter ContentBundleTests`
Expected: PASS — 4 tests pass.

- [ ] **Step 7: Commit**

```bash
git add CoastalCore
git commit -m "feat: add bundled South Florida content and ContentBundle loader"
```

---

### Task 5: ContentValidator

**Files:**
- Create: `CoastalCore/Sources/CoastalCore/Content/ContentValidator.swift`
- Test: `CoastalCore/Tests/CoastalCoreTests/ContentValidatorTests.swift`

> Implements the spec's content-validation rule: every species has ≥1 protocol, every protocol points to a real species, every protocol has a non-empty contact phone, and species `protocolIDs` resolve to real protocols. This is the guard that prevents a volunteer hitting a dead end in the field.

- [ ] **Step 1: Write failing tests**

`CoastalCore/Tests/CoastalCoreTests/ContentValidatorTests.swift`:

```swift
import XCTest
@testable import CoastalCore

final class ContentValidatorTests: XCTestCase {
    func test_bundledContentIsValid() throws {
        let bundle = try ContentBundle.loadBundled()
        let issues = ContentValidator.validate(bundle)
        XCTAssertEqual(issues, [], "Bundled content should have no validation issues: \(issues)")
    }

    func test_detectsSpeciesWithoutProtocol() {
        let species = Species(
            id: "orphan", commonName: "Orphan", scientificName: "X y",
            category: .other, protectedStatus: .common,
            traits: [], referencePhotoNames: [], protocolIDs: []
        )
        let bundle = ContentBundle(species: [species], protocols: [])
        let issues = ContentValidator.validate(bundle)
        XCTAssertTrue(issues.contains(.speciesHasNoProtocol("orphan")))
    }

    func test_detectsProtocolWithUnknownSpecies() {
        let proto = ResponseProtocol(
            id: "ghost", speciesID: "missing", condition: .unknown, urgency: .info,
            dos: ["x"], donts: [], contactName: "FWC", contactPhone: "888-404-3922"
        )
        let bundle = ContentBundle(species: [], protocols: [proto])
        let issues = ContentValidator.validate(bundle)
        XCTAssertTrue(issues.contains(.protocolReferencesUnknownSpecies(protocolID: "ghost", speciesID: "missing")))
    }

    func test_detectsProtocolWithEmptyContactPhone() {
        let species = Species(
            id: "s", commonName: "S", scientificName: "S s",
            category: .other, protectedStatus: .common,
            traits: [], referencePhotoNames: [], protocolIDs: ["p"]
        )
        let proto = ResponseProtocol(
            id: "p", speciesID: "s", condition: .unknown, urgency: .info,
            dos: ["x"], donts: [], contactName: "FWC", contactPhone: "   "
        )
        let bundle = ContentBundle(species: [species], protocols: [proto])
        let issues = ContentValidator.validate(bundle)
        XCTAssertTrue(issues.contains(.protocolHasNoContact("p")))
    }
}
```

- [ ] **Step 2: Run to verify it fails**

Run: `cd CoastalCore && swift test --filter ContentValidatorTests`
Expected: FAIL — `cannot find 'ContentValidator' in scope`.

- [ ] **Step 3: Create `ContentValidator`**

`CoastalCore/Sources/CoastalCore/Content/ContentValidator.swift`:

```swift
import Foundation

/// A single content problem found during validation.
public enum ContentIssue: Error, Equatable {
    case speciesHasNoProtocol(String)
    case protocolReferencesUnknownSpecies(protocolID: String, speciesID: String)
    case protocolHasNoContact(String)
    case speciesReferencesUnknownProtocol(speciesID: String, protocolID: String)
}

/// Validates referential integrity and safety rules of bundled content.
public enum ContentValidator {
    public static func validate(_ bundle: ContentBundle) -> [ContentIssue] {
        var issues: [ContentIssue] = []
        let speciesIDs = Set(bundle.species.map(\.id))
        let protocolIDs = Set(bundle.protocols.map(\.id))
        let speciesIDsWithProtocol = Set(bundle.protocols.map(\.speciesID))

        for species in bundle.species {
            if !speciesIDsWithProtocol.contains(species.id) {
                issues.append(.speciesHasNoProtocol(species.id))
            }
            for pid in species.protocolIDs where !protocolIDs.contains(pid) {
                issues.append(.speciesReferencesUnknownProtocol(speciesID: species.id, protocolID: pid))
            }
        }

        for proto in bundle.protocols {
            if !speciesIDs.contains(proto.speciesID) {
                issues.append(.protocolReferencesUnknownSpecies(protocolID: proto.id, speciesID: proto.speciesID))
            }
            if proto.contactPhone.trimmingCharacters(in: .whitespaces).isEmpty {
                issues.append(.protocolHasNoContact(proto.id))
            }
        }

        return issues
    }
}
```

- [ ] **Step 4: Run to verify it passes**

Run: `cd CoastalCore && swift test --filter ContentValidatorTests`
Expected: PASS — 4 tests pass. (If `test_bundledContentIsValid` fails, the seed JSON has a real integrity bug — fix the JSON, not the test.)

- [ ] **Step 5: Commit**

```bash
git add CoastalCore
git commit -m "feat: add ContentValidator for referential integrity and safety rules"
```

---

### Task 6: ProtocolSelector

**Files:**
- Create: `CoastalCore/Sources/CoastalCore/Logic/ProtocolSelector.swift`
- Test: `CoastalCore/Tests/CoastalCoreTests/ProtocolSelectorTests.swift`

> The pure rule that turns an identified species + assessed condition into the protocol to show. Exact match wins; otherwise fall back to the species' `unknown`-condition protocol; otherwise `nil`.

- [ ] **Step 1: Write failing tests**

`CoastalCore/Tests/CoastalCoreTests/ProtocolSelectorTests.swift`:

```swift
import XCTest
@testable import CoastalCore

final class ProtocolSelectorTests: XCTestCase {
    private func makeSelector() throws -> ProtocolSelector {
        let bundle = try ContentBundle.loadBundled()
        return ProtocolSelector(protocols: bundle.protocols)
    }

    func test_exactMatchOnSpeciesAndCondition() throws {
        let selector = try makeSelector()
        let proto = selector.select(speciesID: "loggerhead-sea-turtle", condition: .injured)
        XCTAssertEqual(proto?.id, "loggerhead-injured")
    }

    func test_fallsBackToUnknownConditionForSameSpecies() throws {
        let selector = try makeSelector()
        // No "entangled" protocol exists for loggerhead; expect the unknown fallback.
        let proto = selector.select(speciesID: "loggerhead-sea-turtle", condition: .entangled)
        XCTAssertEqual(proto?.id, "loggerhead-unknown")
    }

    func test_returnsNilWhenSpeciesHasNoProtocols() throws {
        let selector = try makeSelector()
        let proto = selector.select(speciesID: "no-such-species", condition: .injured)
        XCTAssertNil(proto)
    }
}
```

- [ ] **Step 2: Run to verify it fails**

Run: `cd CoastalCore && swift test --filter ProtocolSelectorTests`
Expected: FAIL — `cannot find 'ProtocolSelector' in scope`.

- [ ] **Step 3: Create `ProtocolSelector`**

`CoastalCore/Sources/CoastalCore/Logic/ProtocolSelector.swift`:

```swift
import Foundation

/// Selects the protocol to present for an identified species + condition.
public struct ProtocolSelector: Sendable {
    private let protocols: [ResponseProtocol]

    public init(protocols: [ResponseProtocol]) {
        self.protocols = protocols
    }

    public func select(speciesID: String, condition: Condition) -> ResponseProtocol? {
        if let exact = protocols.first(where: { $0.speciesID == speciesID && $0.condition == condition }) {
            return exact
        }
        return protocols.first(where: { $0.speciesID == speciesID && $0.condition == .unknown })
    }
}
```

- [ ] **Step 4: Run to verify it passes**

Run: `cd CoastalCore && swift test --filter ProtocolSelectorTests`
Expected: PASS — 3 tests pass.

- [ ] **Step 5: Commit**

```bash
git add CoastalCore
git commit -m "feat: add ProtocolSelector matching logic"
```

---

### Task 7: SyncQueue + SightingUploader

**Files:**
- Create: `CoastalCore/Sources/CoastalCore/Sync/SightingUploader.swift`
- Create: `CoastalCore/Sources/CoastalCore/Sync/SyncQueue.swift`
- Test: `CoastalCore/Tests/CoastalCoreTests/SyncQueueTests.swift`

> The offline state machine. Sightings enqueue as `.pending`. `flush()` attempts to upload each via an injected `SightingUploader`; successes become `.synced`, failures become `.failed` and remain queued for the next flush. No real network here — the app layer (Plan 2) provides a Supabase-backed uploader.

- [ ] **Step 1: Write failing tests**

`CoastalCore/Tests/CoastalCoreTests/SyncQueueTests.swift`:

```swift
import XCTest
@testable import CoastalCore

final class SyncQueueTests: XCTestCase {
    /// Records uploads and can be told to fail a given number of times first.
    final class MockUploader: SightingUploader, @unchecked Sendable {
        private let lock = NSLock()
        private(set) var uploadedIDs: [UUID] = []
        var failuresRemaining: Int

        init(failuresRemaining: Int = 0) { self.failuresRemaining = failuresRemaining }

        func upload(_ sighting: Sighting) async throws {
            lock.lock(); defer { lock.unlock() }
            if failuresRemaining > 0 {
                failuresRemaining -= 1
                throw UploadError.network
            }
            uploadedIDs.append(sighting.id)
        }

        enum UploadError: Error { case network }
    }

    private func sighting() -> Sighting {
        Sighting(speciesID: "loggerhead-sea-turtle", condition: .injured, notes: "test")
    }

    func test_flushMarksUploadedSightingsAsSynced() async {
        let uploader = MockUploader()
        let queue = SyncQueue(uploader: uploader)
        await queue.enqueue(sighting())

        let results = await queue.flush()

        XCTAssertEqual(results.count, 1)
        XCTAssertEqual(results.first?.syncStatus, .synced)
        XCTAssertEqual(uploader.uploadedIDs.count, 1)
        let pending = await queue.pendingCount()
        XCTAssertEqual(pending, 0)
    }

    func test_flushKeepsFailedSightingsQueuedAsFailed() async {
        let uploader = MockUploader(failuresRemaining: 1)
        let queue = SyncQueue(uploader: uploader)
        await queue.enqueue(sighting())

        let results = await queue.flush()

        XCTAssertEqual(results.first?.syncStatus, .failed)
        let pending = await queue.pendingCount()
        XCTAssertEqual(pending, 1, "Failed sighting should remain queued")
    }

    func test_retryAfterFailureEventuallySyncs() async {
        let uploader = MockUploader(failuresRemaining: 1)
        let queue = SyncQueue(uploader: uploader)
        await queue.enqueue(sighting())

        _ = await queue.flush()        // first attempt fails
        let second = await queue.flush() // retry succeeds

        XCTAssertEqual(second.first?.syncStatus, .synced)
        let pending = await queue.pendingCount()
        XCTAssertEqual(pending, 0)
    }
}
```

- [ ] **Step 2: Run to verify it fails**

Run: `cd CoastalCore && swift test --filter SyncQueueTests`
Expected: FAIL — `cannot find 'SyncQueue' in scope` / `cannot find type 'SightingUploader'`.

- [ ] **Step 3: Create `SightingUploader`**

`CoastalCore/Sources/CoastalCore/Sync/SightingUploader.swift`:

```swift
import Foundation

/// Abstracts the network upload of a sighting, so SyncQueue is testable
/// and has no direct backend dependency. Implemented in the app layer.
public protocol SightingUploader: Sendable {
    func upload(_ sighting: Sighting) async throws
}
```

- [ ] **Step 4: Create `SyncQueue`**

`CoastalCore/Sources/CoastalCore/Sync/SyncQueue.swift`:

```swift
import Foundation

/// Offline-first upload queue. Holds sightings until they upload successfully.
public actor SyncQueue {
    private var queued: [Sighting]
    private let uploader: SightingUploader

    public init(uploader: SightingUploader, initial: [Sighting] = []) {
        self.uploader = uploader
        self.queued = initial
    }

    public func enqueue(_ sighting: Sighting) {
        var s = sighting
        s.syncStatus = .pending
        queued.append(s)
    }

    public func pendingCount() -> Int {
        queued.count
    }

    /// Attempts to upload every queued sighting. Returns the attempted
    /// sightings with their resulting status. Synced ones leave the queue;
    /// failed ones stay for the next flush.
    @discardableResult
    public func flush() async -> [Sighting] {
        var attempted: [Sighting] = []
        var stillQueued: [Sighting] = []

        for var sighting in queued {
            do {
                try await uploader.upload(sighting)
                sighting.syncStatus = .synced
            } catch {
                sighting.syncStatus = .failed
                stillQueued.append(sighting)
            }
            attempted.append(sighting)
        }

        queued = stillQueued
        return attempted
    }
}
```

- [ ] **Step 5: Run to verify it passes**

Run: `cd CoastalCore && swift test --filter SyncQueueTests`
Expected: PASS — 3 tests pass.

- [ ] **Step 6: Commit**

```bash
git add CoastalCore
git commit -m "feat: add offline SyncQueue with injectable uploader"
```

---

### Task 8: End-to-end integration test

**Files:**
- Test: `CoastalCore/Tests/CoastalCoreTests/IntegrationTests.swift`

> Proves the full offline field flow at the domain level: load content → validate → identify species → assess condition → select protocol → create + enqueue sighting → flush sync.

- [ ] **Step 1: Write the integration test**

`CoastalCore/Tests/CoastalCoreTests/IntegrationTests.swift`:

```swift
import XCTest
@testable import CoastalCore

final class IntegrationTests: XCTestCase {
    final class OkUploader: SightingUploader, @unchecked Sendable {
        private let lock = NSLock()
        private(set) var count = 0
        func upload(_ sighting: Sighting) async throws {
            lock.lock(); count += 1; lock.unlock()
        }
    }

    func test_fullFieldFlow_offlineThenSync() async throws {
        // 1. Load + validate bundled content (offline, first launch).
        let bundle = try ContentBundle.loadBundled()
        XCTAssertEqual(ContentValidator.validate(bundle), [])

        // 2. Volunteer browses field guide, picks a species.
        let species = bundle.species(withID: "loggerhead-sea-turtle")
        XCTAssertNotNil(species)

        // 3. Assess condition -> select protocol.
        let selector = ProtocolSelector(protocols: bundle.protocols)
        let proto = selector.select(speciesID: species!.id, condition: .injured)
        XCTAssertEqual(proto?.urgency, .urgent)
        XCTAssertEqual(proto?.contactPhone, "888-404-3922")

        // 4. Create the sighting locally (still offline).
        let sighting = Sighting(
            speciesID: species!.id,
            condition: .injured,
            notes: "On the beach near the dunes",
            latitude: 25.79, longitude: -80.13,
            shownProtocolID: proto?.id
        )

        // 5. Queue it, then sync once signal returns.
        let uploader = OkUploader()
        let queue = SyncQueue(uploader: uploader)
        await queue.enqueue(sighting)
        let results = await queue.flush()

        XCTAssertEqual(results.first?.syncStatus, .synced)
        XCTAssertEqual(uploader.count, 1)
        let pending = await queue.pendingCount()
        XCTAssertEqual(pending, 0)
    }
}
```

- [ ] **Step 2: Run the full suite**

Run: `cd CoastalCore && swift test`
Expected: PASS — every test across all files passes.

- [ ] **Step 3: Commit**

```bash
git add CoastalCore
git commit -m "test: add end-to-end offline field-flow integration test"
```

---

## Self-Review Notes

- **Spec coverage:** Data model (Species/Protocol/Sighting) → Tasks 2–3. Bundled offline content + first-launch availability → Task 4. Content-validation rule (every species has a protocol, valid contacts) → Task 5. Protocol = species + condition selection → Task 6. Offline-first capture + queue + retry sync → Task 7. Full offline flow → Task 8. UI screens, persistence, GPS, camera, Supabase, and the Core ML slot are intentionally **out of scope for this package** and belong to Plan 2 (iOS app) and Plan 3 (backend).
- **Naming consistency:** `ResponseProtocol` (not `Protocol`) used throughout; `select(speciesID:condition:)`, `loadBundled()`, `validate(_:)`, `enqueue(_:)`, `flush()`, `pendingCount()` consistent across tasks and tests.
- **No placeholders:** every step contains complete code or an exact command with expected output.
```
