# Coastal App — Plan 1 of 3: CoastalCore Foundation Additions

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add the domain types and backend-seam protocols the iOS app needs — `UserProfile`, `VolunteerTask`, `AuthProvider`/`ProfileProvider` (with sample-data stubs), and a `SpeciesClassifier` Core ML seam — to the existing `CoastalCore` package, fully test-driven with a new XCTest target.

**Architecture:** Pure-Swift, platform-agnostic additions to `CoastalCore` (no SwiftUI/SwiftData/CoreLocation/Supabase). New value types are `Codable`/`Sendable`. Backend access is expressed as `async` protocols (mirroring the existing `SightingUploader`), with `Stub*` implementations returning deterministic sample data so the app — and these tests — run with no backend. A new `Tests/CoastalCoreTests` XCTest target runs via `swift test` (XCTest is now available since Xcode 16.2 is installed).

**Tech Stack:** Swift 6, Swift Package Manager, XCTest, Foundation.

**Plan position:** Phase 1, Plan 2 of the project, sub-plan 1 of 3. Builds on the completed `CoastalCore` package; precedes Plan 2 (app shell) and Plan 3 (screens). Spec: `docs/superpowers/specs/2026-06-13-coastal-ios-app-design.md`.

---

## File Structure

**Create:**
- `CoastalCore/Sources/CoastalCore/Models/UserProfile.swift` — the volunteer's account record.
- `CoastalCore/Sources/CoastalCore/Models/VolunteerTask.swift` — a task assigned to a volunteer.
- `CoastalCore/Sources/CoastalCore/Providers/AuthProvider.swift` — session/sign-in seam + `AuthSession`.
- `CoastalCore/Sources/CoastalCore/Providers/ProfileProvider.swift` — profile + assigned-tasks seam.
- `CoastalCore/Sources/CoastalCore/Providers/SampleData.swift` — deterministic sample profile/tasks/session.
- `CoastalCore/Sources/CoastalCore/Providers/StubProviders.swift` — `StubAuthProvider`, `StubProfileProvider`.
- `CoastalCore/Sources/CoastalCore/Logic/SpeciesClassifier.swift` — Core ML seam protocol + `SpeciesCandidate` + `NoopSpeciesClassifier`.
- `CoastalCore/Tests/CoastalCoreTests/UserProfileTests.swift`
- `CoastalCore/Tests/CoastalCoreTests/VolunteerTaskTests.swift`
- `CoastalCore/Tests/CoastalCoreTests/StubProviderTests.swift`
- `CoastalCore/Tests/CoastalCoreTests/SpeciesClassifierTests.swift`

**Modify:**
- `CoastalCore/Package.swift` — add the `CoastalCoreTests` test target.
- `CoastalCore/Sources/CoastalCore/Models/Enums.swift` — add `VolunteerRole`, `TaskKind`, `TaskStatus`.

**Untouched:** the existing `CoastalCoreSpecs` executable target (the 44-check integration spec) stays as-is and keeps working.

---

### Task 1: Add the XCTest target

**Files:**
- Modify: `CoastalCore/Package.swift`
- Create: `CoastalCore/Tests/CoastalCoreTests/SmokeTests.swift`

- [ ] **Step 1: Add the test target to `Package.swift`**

In `CoastalCore/Package.swift`, add a `.testTarget` to the `targets:` array, after the `CoastalCoreSpecs` executable target:

```swift
        .executableTarget(
            name: "CoastalCoreSpecs",
            dependencies: ["CoastalCore"]
        ),
        .testTarget(
            name: "CoastalCoreTests",
            dependencies: ["CoastalCore"]
        )
```

- [ ] **Step 2: Write a smoke test**

Create `CoastalCore/Tests/CoastalCoreTests/SmokeTests.swift`:

```swift
import XCTest
@testable import CoastalCore

final class SmokeTests: XCTestCase {
    func testBundledContentLoads() throws {
        let bundle = try ContentBundle.loadBundled()
        XCTAssertFalse(bundle.species.isEmpty)
        XCTAssertFalse(bundle.protocols.isEmpty)
    }
}
```

- [ ] **Step 3: Run the test target**

Run: `cd CoastalCore && swift test --filter SmokeTests`
Expected: PASS — `Test Suite 'SmokeTests' passed`, 1 test.

- [ ] **Step 4: Commit**

```bash
cd CoastalCore
git add Package.swift Tests/CoastalCoreTests/SmokeTests.swift
git commit -m "test: add CoastalCoreTests XCTest target with smoke test"
```

---

### Task 2: Add the new enums

**Files:**
- Modify: `CoastalCore/Sources/CoastalCore/Models/Enums.swift`
- Create: `CoastalCore/Tests/CoastalCoreTests/EnumsTests.swift`

- [ ] **Step 1: Write the failing test**

Create `CoastalCore/Tests/CoastalCoreTests/EnumsTests.swift`:

```swift
import XCTest
@testable import CoastalCore

final class EnumsTests: XCTestCase {
    func testVolunteerRoleRawValue() {
        XCTAssertEqual(VolunteerRole.volunteer.rawValue, "volunteer")
    }

    func testTaskKindCases() {
        XCTAssertEqual(Set(TaskKind.allCases), [.nestSurvey, .photoLog, .general])
    }

    func testTaskStatusRoundTrips() throws {
        let data = try JSONEncoder().encode(TaskStatus.done)
        let decoded = try JSONDecoder().decode(TaskStatus.self, from: data)
        XCTAssertEqual(decoded, .done)
    }
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd CoastalCore && swift test --filter EnumsTests`
Expected: BUILD FAILURE — `cannot find 'VolunteerRole' in scope` (and `TaskKind`, `TaskStatus`).

- [ ] **Step 3: Implement the enums**

Append to `CoastalCore/Sources/CoastalCore/Models/Enums.swift`:

```swift

/// The volunteer's role. Single role this iteration; reserved for future expansion.
public enum VolunteerRole: String, Codable, Sendable {
    case volunteer
}

/// The kind of task a volunteer is assigned.
public enum TaskKind: String, Codable, CaseIterable, Sendable {
    case nestSurvey, photoLog, general
}

/// Whether an assigned task is still outstanding.
public enum TaskStatus: String, Codable, CaseIterable, Sendable {
    case pending, done
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `cd CoastalCore && swift test --filter EnumsTests`
Expected: PASS — 3 tests.

- [ ] **Step 5: Commit**

```bash
cd CoastalCore
git add Sources/CoastalCore/Models/Enums.swift Tests/CoastalCoreTests/EnumsTests.swift
git commit -m "feat: add VolunteerRole, TaskKind, TaskStatus enums"
```

---

### Task 3: Add the `UserProfile` model

**Files:**
- Create: `CoastalCore/Sources/CoastalCore/Models/UserProfile.swift`
- Create: `CoastalCore/Tests/CoastalCoreTests/UserProfileTests.swift`

- [ ] **Step 1: Write the failing test**

Create `CoastalCore/Tests/CoastalCoreTests/UserProfileTests.swift`:

```swift
import XCTest
@testable import CoastalCore

final class UserProfileTests: XCTestCase {
    func testCodableRoundTrip() throws {
        let profile = UserProfile(
            id: UUID(uuidString: "11111111-1111-1111-1111-111111111111")!,
            displayName: "Maria Reyes",
            email: "maria@example.org",
            organizationName: "South Florida Coastal Watch",
            role: .volunteer
        )
        let data = try JSONEncoder().encode(profile)
        let decoded = try JSONDecoder().decode(UserProfile.self, from: data)
        XCTAssertEqual(decoded, profile)
    }

    func testIdentifiableUsesID() {
        let id = UUID()
        let profile = UserProfile(id: id, displayName: "X", email: "x@y.z",
                                  organizationName: "Org", role: .volunteer)
        XCTAssertEqual(profile.id, id)
    }
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd CoastalCore && swift test --filter UserProfileTests`
Expected: BUILD FAILURE — `cannot find 'UserProfile' in scope`.

- [ ] **Step 3: Implement the model**

Create `CoastalCore/Sources/CoastalCore/Models/UserProfile.swift`:

```swift
import Foundation

/// A volunteer's account record. Synced from the backend, cached locally.
public struct UserProfile: Codable, Identifiable, Equatable, Sendable {
    public let id: UUID
    public var displayName: String
    public var email: String
    /// The non-profit the volunteer reports to.
    public var organizationName: String
    public var role: VolunteerRole

    public init(
        id: UUID = UUID(),
        displayName: String,
        email: String,
        organizationName: String,
        role: VolunteerRole = .volunteer
    ) {
        self.id = id
        self.displayName = displayName
        self.email = email
        self.organizationName = organizationName
        self.role = role
    }
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `cd CoastalCore && swift test --filter UserProfileTests`
Expected: PASS — 2 tests.

- [ ] **Step 5: Commit**

```bash
cd CoastalCore
git add Sources/CoastalCore/Models/UserProfile.swift Tests/CoastalCoreTests/UserProfileTests.swift
git commit -m "feat: add UserProfile model"
```

---

### Task 4: Add the `VolunteerTask` model

**Files:**
- Create: `CoastalCore/Sources/CoastalCore/Models/VolunteerTask.swift`
- Create: `CoastalCore/Tests/CoastalCoreTests/VolunteerTaskTests.swift`

- [ ] **Step 1: Write the failing test**

Create `CoastalCore/Tests/CoastalCoreTests/VolunteerTaskTests.swift`:

```swift
import XCTest
@testable import CoastalCore

final class VolunteerTaskTests: XCTestCase {
    func testCodableRoundTrip() throws {
        let task = VolunteerTask(
            id: UUID(uuidString: "22222222-2222-2222-2222-222222222222")!,
            title: "Survey Lot 4 for new turtle nests",
            detail: "Walk the dune line and flag fresh crawls.",
            dueDate: Date(timeIntervalSince1970: 1_781_337_600),
            locationName: "Crandon Beach",
            latitude: 25.71,
            longitude: -80.16,
            kind: .nestSurvey,
            status: .pending,
            assignedToUserID: UUID(uuidString: "11111111-1111-1111-1111-111111111111")!
        )
        let data = try JSONEncoder().encode(task)
        let decoded = try JSONDecoder().decode(VolunteerTask.self, from: data)
        XCTAssertEqual(decoded, task)
    }

    func testLocationCoordinatesAreOptional() {
        let task = VolunteerTask(
            title: "Weekly reef-health photo log",
            detail: "Photograph the marked reef transect.",
            dueDate: Date(timeIntervalSince1970: 1_781_337_600),
            locationName: "Biscayne",
            kind: .photoLog,
            status: .pending,
            assignedToUserID: UUID()
        )
        XCTAssertNil(task.latitude)
        XCTAssertNil(task.longitude)
    }
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd CoastalCore && swift test --filter VolunteerTaskTests`
Expected: BUILD FAILURE — `cannot find 'VolunteerTask' in scope`.

- [ ] **Step 3: Implement the model**

Create `CoastalCore/Sources/CoastalCore/Models/VolunteerTask.swift`:

```swift
import Foundation

/// A task assigned to a volunteer by the non-profit. Assigned outside this app;
/// the iOS client only consumes it. Synced from the backend, cached locally.
public struct VolunteerTask: Codable, Identifiable, Equatable, Sendable {
    public let id: UUID
    public var title: String
    public var detail: String
    public var dueDate: Date
    public var locationName: String
    public var latitude: Double?
    public var longitude: Double?
    public var kind: TaskKind
    public var status: TaskStatus
    public var assignedToUserID: UUID

    public init(
        id: UUID = UUID(),
        title: String,
        detail: String,
        dueDate: Date,
        locationName: String,
        latitude: Double? = nil,
        longitude: Double? = nil,
        kind: TaskKind,
        status: TaskStatus = .pending,
        assignedToUserID: UUID
    ) {
        self.id = id
        self.title = title
        self.detail = detail
        self.dueDate = dueDate
        self.locationName = locationName
        self.latitude = latitude
        self.longitude = longitude
        self.kind = kind
        self.status = status
        self.assignedToUserID = assignedToUserID
    }
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `cd CoastalCore && swift test --filter VolunteerTaskTests`
Expected: PASS — 2 tests.

- [ ] **Step 5: Commit**

```bash
cd CoastalCore
git add Sources/CoastalCore/Models/VolunteerTask.swift Tests/CoastalCoreTests/VolunteerTaskTests.swift
git commit -m "feat: add VolunteerTask model"
```

---

### Task 5: Add the provider protocols and `AuthSession`

**Files:**
- Create: `CoastalCore/Sources/CoastalCore/Providers/AuthProvider.swift`
- Create: `CoastalCore/Sources/CoastalCore/Providers/ProfileProvider.swift`

(No standalone test here — protocols are exercised by the stub-provider tests in Task 7. This task only introduces the types they depend on, then verifies the package still builds.)

- [ ] **Step 1: Create `AuthProvider.swift`**

Create `CoastalCore/Sources/CoastalCore/Providers/AuthProvider.swift`:

```swift
import Foundation

/// An authenticated volunteer session. Cached locally so the app works offline.
public struct AuthSession: Codable, Equatable, Sendable {
    public let userID: UUID
    public let token: String

    public init(userID: UUID, token: String) {
        self.userID = userID
        self.token = token
    }
}

/// Sign-in / session seam. Implemented by a stub now, Supabase in Plan 3.
public protocol AuthProvider: Sendable {
    /// The cached session, if the volunteer is signed in. Works offline.
    func currentSession() async -> AuthSession?
    func signIn(email: String, password: String) async throws -> AuthSession
    func signOut() async
}
```

- [ ] **Step 2: Create `ProfileProvider.swift`**

Create `CoastalCore/Sources/CoastalCore/Providers/ProfileProvider.swift`:

```swift
import Foundation

/// Profile + assigned-tasks seam. Implemented by a stub now, Supabase in Plan 3.
public protocol ProfileProvider: Sendable {
    func profile(for userID: UUID) async throws -> UserProfile
    func assignedTasks(for userID: UUID) async throws -> [VolunteerTask]
}
```

- [ ] **Step 3: Verify the package builds**

Run: `cd CoastalCore && swift build`
Expected: `Build complete!` with no errors.

- [ ] **Step 4: Commit**

```bash
cd CoastalCore
git add Sources/CoastalCore/Providers/AuthProvider.swift Sources/CoastalCore/Providers/ProfileProvider.swift
git commit -m "feat: add AuthProvider and ProfileProvider seams"
```

---

### Task 6: Add deterministic sample data

**Files:**
- Create: `CoastalCore/Sources/CoastalCore/Providers/SampleData.swift`
- Create: `CoastalCore/Tests/CoastalCoreTests/SampleDataTests.swift`

- [ ] **Step 1: Write the failing test**

Create `CoastalCore/Tests/CoastalCoreTests/SampleDataTests.swift`:

```swift
import XCTest
@testable import CoastalCore

final class SampleDataTests: XCTestCase {
    func testProfileMatchesSessionUser() {
        XCTAssertEqual(SampleData.profile.id, SampleData.session.userID)
        XCTAssertEqual(SampleData.profile.role, .volunteer)
    }

    func testTasksAreAssignedToSampleUserAndPending() {
        XCTAssertEqual(SampleData.tasks.count, 2)
        for task in SampleData.tasks {
            XCTAssertEqual(task.assignedToUserID, SampleData.profile.id)
            XCTAssertEqual(task.status, .pending)
        }
    }

    func testFirstTaskIsTheNestSurvey() {
        let first = SampleData.tasks[0]
        XCTAssertEqual(first.title, "Survey Lot 4 for new turtle nests")
        XCTAssertEqual(first.kind, .nestSurvey)
    }
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd CoastalCore && swift test --filter SampleDataTests`
Expected: BUILD FAILURE — `cannot find 'SampleData' in scope`.

- [ ] **Step 3: Implement the sample data**

Create `CoastalCore/Sources/CoastalCore/Providers/SampleData.swift`:

```swift
import Foundation

/// Deterministic sample data for the stub providers and previews.
/// Replaced by real backend data in Plan 3.
public enum SampleData {
    public static let userID = UUID(uuidString: "11111111-1111-1111-1111-111111111111")!

    public static let session = AuthSession(userID: userID, token: "sample-token")

    public static let profile = UserProfile(
        id: userID,
        displayName: "Maria Reyes",
        email: "maria@example.org",
        organizationName: "South Florida Coastal Watch",
        role: .volunteer
    )

    public static let tasks: [VolunteerTask] = [
        VolunteerTask(
            id: UUID(uuidString: "22222222-2222-2222-2222-222222222222")!,
            title: "Survey Lot 4 for new turtle nests",
            detail: "Walk the dune line and flag fresh crawls.",
            dueDate: Date(timeIntervalSince1970: 1_781_337_600),
            locationName: "Crandon Beach",
            latitude: 25.71,
            longitude: -80.16,
            kind: .nestSurvey,
            status: .pending,
            assignedToUserID: userID
        ),
        VolunteerTask(
            id: UUID(uuidString: "33333333-3333-3333-3333-333333333333")!,
            title: "Weekly reef-health photo log",
            detail: "Photograph the marked reef transect.",
            dueDate: Date(timeIntervalSince1970: 1_781_337_600),
            locationName: "Biscayne National Park",
            kind: .photoLog,
            status: .pending,
            assignedToUserID: userID
        )
    ]
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `cd CoastalCore && swift test --filter SampleDataTests`
Expected: PASS — 3 tests.

- [ ] **Step 5: Commit**

```bash
cd CoastalCore
git add Sources/CoastalCore/Providers/SampleData.swift Tests/CoastalCoreTests/SampleDataTests.swift
git commit -m "feat: add deterministic SampleData for stub providers"
```

---

### Task 7: Add the stub providers

**Files:**
- Create: `CoastalCore/Sources/CoastalCore/Providers/StubProviders.swift`
- Create: `CoastalCore/Tests/CoastalCoreTests/StubProviderTests.swift`

- [ ] **Step 1: Write the failing test**

Create `CoastalCore/Tests/CoastalCoreTests/StubProviderTests.swift`:

```swift
import XCTest
@testable import CoastalCore

final class StubProviderTests: XCTestCase {
    func testStubAuthReturnsSampleSession() async {
        let auth = StubAuthProvider()
        let session = await auth.currentSession()
        XCTAssertEqual(session, SampleData.session)
    }

    func testStubAuthSignInReturnsSession() async throws {
        let auth = StubAuthProvider()
        let session = try await auth.signIn(email: "a@b.c", password: "pw")
        XCTAssertEqual(session.userID, SampleData.userID)
    }

    func testStubProfileReturnsSampleProfile() async throws {
        let provider = StubProfileProvider()
        let profile = try await provider.profile(for: SampleData.userID)
        XCTAssertEqual(profile, SampleData.profile)
    }

    func testStubProfileReturnsAssignedTasks() async throws {
        let provider = StubProfileProvider()
        let tasks = try await provider.assignedTasks(for: SampleData.userID)
        XCTAssertEqual(tasks, SampleData.tasks)
    }
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd CoastalCore && swift test --filter StubProviderTests`
Expected: BUILD FAILURE — `cannot find 'StubAuthProvider' in scope` (and `StubProfileProvider`).

- [ ] **Step 3: Implement the stubs**

Create `CoastalCore/Sources/CoastalCore/Providers/StubProviders.swift`:

```swift
import Foundation

/// Sample-data `AuthProvider`. No network; always "signed in" as the sample user.
public struct StubAuthProvider: AuthProvider {
    public init() {}

    public func currentSession() async -> AuthSession? {
        SampleData.session
    }

    public func signIn(email: String, password: String) async throws -> AuthSession {
        SampleData.session
    }

    public func signOut() async {}
}

/// Sample-data `ProfileProvider`. Returns the bundled sample profile and tasks.
public struct StubProfileProvider: ProfileProvider {
    public init() {}

    public func profile(for userID: UUID) async throws -> UserProfile {
        SampleData.profile
    }

    public func assignedTasks(for userID: UUID) async throws -> [VolunteerTask] {
        SampleData.tasks
    }
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `cd CoastalCore && swift test --filter StubProviderTests`
Expected: PASS — 4 tests.

- [ ] **Step 5: Commit**

```bash
cd CoastalCore
git add Sources/CoastalCore/Providers/StubProviders.swift Tests/CoastalCoreTests/StubProviderTests.swift
git commit -m "feat: add StubAuthProvider and StubProfileProvider"
```

---

### Task 8: Add the `SpeciesClassifier` Core ML seam

**Files:**
- Create: `CoastalCore/Sources/CoastalCore/Logic/SpeciesClassifier.swift`
- Create: `CoastalCore/Tests/CoastalCoreTests/SpeciesClassifierTests.swift`

- [ ] **Step 1: Write the failing test**

Create `CoastalCore/Tests/CoastalCoreTests/SpeciesClassifierTests.swift`:

```swift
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
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd CoastalCore && swift test --filter SpeciesClassifierTests`
Expected: BUILD FAILURE — `cannot find 'NoopSpeciesClassifier' in scope` (and `SpeciesCandidate`).

- [ ] **Step 3: Implement the seam**

Create `CoastalCore/Sources/CoastalCore/Logic/SpeciesClassifier.swift`:

```swift
import Foundation

/// A ranked identification guess from the (future) Core ML model.
public struct SpeciesCandidate: Equatable, Sendable {
    /// Matches `Species.id`.
    public let speciesID: String
    /// 0...1 model confidence.
    public let confidence: Double

    public init(speciesID: String, confidence: Double) {
        self.speciesID = speciesID
        self.confidence = confidence
    }
}

/// Phase-2 Core ML seam: photo -> ranked species candidates.
/// Phase 1 ships `NoopSpeciesClassifier`; the trained model drops in later.
public protocol SpeciesClassifier: Sendable {
    func classify(imageData: Data) async -> [SpeciesCandidate]
}

/// Phase-1 placeholder: no model yet, so it returns no candidates and the app
/// falls back to manual field-guide identification.
public struct NoopSpeciesClassifier: SpeciesClassifier {
    public init() {}

    public func classify(imageData: Data) async -> [SpeciesCandidate] {
        []
    }
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `cd CoastalCore && swift test --filter SpeciesClassifierTests`
Expected: PASS — 2 tests.

- [ ] **Step 5: Commit**

```bash
cd CoastalCore
git add Sources/CoastalCore/Logic/SpeciesClassifier.swift Tests/CoastalCoreTests/SpeciesClassifierTests.swift
git commit -m "feat: add SpeciesClassifier Core ML seam with no-op stub"
```

---

### Task 9: Full-suite verification

- [ ] **Step 1: Run the entire XCTest suite**

Run: `cd CoastalCore && swift test`
Expected: PASS — all suites green (SmokeTests, EnumsTests, UserProfileTests, VolunteerTaskTests, SampleDataTests, StubProviderTests, SpeciesClassifierTests).

- [ ] **Step 2: Confirm the legacy spec executable still passes**

Run: `cd CoastalCore && swift run CoastalCoreSpecs`
Expected: `✅ All specs passed (44 checks)`.

- [ ] **Step 3: Final commit (if anything was adjusted)**

```bash
cd CoastalCore
git status
# If clean, nothing to do. Otherwise:
# git add -A && git commit -m "test: finalize CoastalCore foundation additions"
```

---

## Self-Review

**Spec coverage** (against `2026-06-13-coastal-ios-app-design.md` → "New Data Models" and "Provider seams"):
- `UserProfile` (id, displayName, email, organizationName, role) → Task 3. ✓
- `VolunteerTask` (id, title, detail, dueDate, locationName, lat/long, kind, status, assignedToUserID) → Task 4. ✓
- `VolunteerRole`, `TaskKind`, `TaskStatus` enums → Task 2. ✓
- `AuthProvider`, `ProfileProvider` protocols in CoastalCore → Task 5. ✓
- Stub implementations returning sample data → Tasks 6–7. ✓
- `SpeciesClassifier` seam + no-op stub → Task 8. ✓
- "migrates to XCTest now that Xcode is installed" → Task 1 adds the XCTest target; legacy `CoastalCoreSpecs` retained (Task 9 Step 2). ✓
- Out of scope here (correctly deferred to Plans 2–3): SwiftData `@Model` wrappers, SwiftUI, device services, Supabase implementations.

**Placeholder scan:** No TBD/TODO; every code step shows complete code; every run step shows the exact command and expected output. ✓

**Type consistency:** `SampleData.userID`/`.session`/`.profile`/`.tasks` are defined in Task 6 and consumed identically in Task 7. `AuthSession(userID:token:)`, `UserProfile(id:displayName:email:organizationName:role:)`, and `VolunteerTask(...)` initializer labels match across tasks and tests. `StubAuthProvider`/`StubProfileProvider` conform to the `AuthProvider`/`ProfileProvider` signatures from Task 5. `SpeciesCandidate(speciesID:confidence:)` is consistent across Task 8 test and implementation. ✓

---

## Next plans (not in this document)

- **Plan 2 — Coastal app shell:** XcodeGen project (`brew install xcodegen`), CoastalCore dependency, design system (sand/ocean/green `Color` assets + typography), `TabView` dock navigation with placeholder screens, SwiftData store + `@Model` wrappers mapping to the CoastalCore value types. Verified via `xcodebuild build`.
- **Plan 3 — Screens:** Dashboard, Encyclopedia (list + detail), Report flow (capture → identify → assess → protocol → save), Assistant (static), My Sightings, Settings — wired to the stub providers and `ProtocolSelector`/`SyncQueue`.
