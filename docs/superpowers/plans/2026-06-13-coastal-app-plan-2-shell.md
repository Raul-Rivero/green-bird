# Coastal App — Plan 2 of 3: iOS App Shell

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Stand up a runnable, navigable SwiftUI app target (`Coastal`) that depends on the local `CoastalCore` package — with a beach design system, a five-tab dock of placeholder screens, provider seams injected through the SwiftUI environment, and a SwiftData persistence layer wrapping the `CoastalCore` value types.

**Architecture:** A new XcodeGen-generated Xcode project at the repo root. `project.yml` is the source of truth; the `.xcodeproj` is generated and git-ignored. The app target links `CoastalCore` for all domain logic and adds only presentation, environment, and persistence layers. Domain value types (`Sighting`, `VolunteerTask`, `UserProfile`) stay canonical and platform-free; each gets a thin SwiftData `@Model` wrapper with explicit `init(from:)` / `toValue()` conversions (storing enums as raw-value strings). Backend access is reached through `any AuthProvider` / `any ProfileProvider` existentials placed in `EnvironmentValues`, defaulting to the Plan-1 stubs — Plan 3 swaps in Supabase with no UI change. Screens are placeholders this round; Plan 3 fills them in.

**Tech Stack:** Swift (language mode 5), SwiftUI (app lifecycle), SwiftData, XcodeGen 2.45.4, Xcode 16.2, iOS 17 deployment target (iOS 18.3.1 simulator runtime installed).

**Plan position:** Phase 1, Plan 2 of 3 (the app shell). Builds on the completed `CoastalCore` package (Plan 1 — foundation additions merged to `master`); precedes Plan 3 (screens). Spec: `docs/superpowers/specs/2026-06-13-coastal-ios-app-design.md`.

**Conventions for every task below:**
- All commands run from the repo root `/Users/raulriveromartinez/green-bird` unless noted.
- After editing `project.yml`, **always regenerate** with `xcodegen generate` before building.
- Standard build command:
  `xcodebuild -project Coastal.xcodeproj -scheme Coastal -destination 'platform=iOS Simulator,name=iPhone 16' build`
- Standard test command:
  `xcodebuild test -project Coastal.xcodeproj -scheme Coastal -destination 'platform=iOS Simulator,name=iPhone 16'`
- The `iPhone 16` simulator (`38491881-4519-4B11-B809-7EC0565DF3FD`, iOS 18.3.1) already exists; no device creation needed.

---

## File Structure

**Create (project / config):**
- `project.yml` — XcodeGen spec for the `Coastal` app + `CoastalTests` targets and shared scheme.

**Create (app sources, under `Coastal/`):**
- `Coastal/App/CoastalApp.swift` — `@main` entry; builds the SwiftData `ModelContainer`, hosts `RootView`.
- `Coastal/App/RootView.swift` — the `TabView` dock (Home / Guide / Report / Assistant / Log) + Settings sheet.
- `Coastal/DesignSystem/Color+Hex.swift` — `Color(hex:)` + pure `rgbComponents(hex:)` parser.
- `Coastal/DesignSystem/Theme.swift` — `Theme` color palette + urgency mapping; `AppFont` typography.
- `Coastal/Environment/AppEnvironment.swift` — `EnvironmentValues` keys for `authProvider`, `profileProvider`, `contentBundle`.
- `Coastal/Persistence/SightingRecord.swift` — `@Model` wrapper for `Sighting`.
- `Coastal/Persistence/VolunteerTaskRecord.swift` — `@Model` wrapper for `VolunteerTask`.
- `Coastal/Persistence/UserProfileRecord.swift` — `@Model` wrapper for `UserProfile`.
- `Coastal/Features/Shared/PlaceholderScreen.swift` — reusable themed placeholder view.
- `Coastal/Features/Dashboard/DashboardView.swift`
- `Coastal/Features/Encyclopedia/EncyclopediaView.swift`
- `Coastal/Features/Report/ReportView.swift`
- `Coastal/Features/Assistant/AssistantView.swift`
- `Coastal/Features/Sightings/SightingsView.swift`
- `Coastal/Features/Settings/SettingsView.swift`

**Create (tests, under `CoastalTests/`):**
- `CoastalTests/SmokeTests.swift`
- `CoastalTests/ColorHexTests.swift`
- `CoastalTests/PersistenceMappingTests.swift`
- `CoastalTests/AppEnvironmentTests.swift`

**Modify:**
- `.gitignore` — ignore the generated `Coastal.xcodeproj`.

**Untouched:** the entire `CoastalCore/` package (consumed as a dependency, not modified).

---

### Task 1: Generate the Xcode project and prove the toolchain

Stand up the minimal app + test targets so XcodeGen, the `CoastalCore` link, and the simulator build/test cycle are all verified before any feature code.

**Files:**
- Create: `project.yml`
- Create: `Coastal/App/CoastalApp.swift`
- Create: `Coastal/App/RootView.swift`
- Create: `CoastalTests/SmokeTests.swift`
- Modify: `.gitignore`

- [ ] **Step 1: Ignore the generated project**

Append to `.gitignore`:

```gitignore

# XcodeGen output (project.yml is the source of truth)
Coastal.xcodeproj/
```

- [ ] **Step 2: Write `project.yml`**

Create `project.yml` at the repo root:

```yaml
name: Coastal
options:
  bundleIdPrefix: com.greenbird
  deploymentTarget:
    iOS: "17.0"
  createIntermediateGroups: true
packages:
  CoastalCore:
    path: CoastalCore
targets:
  Coastal:
    type: application
    platform: iOS
    sources:
      - path: Coastal
    dependencies:
      - package: CoastalCore
        product: CoastalCore
    info:
      path: Coastal/Info.plist
      properties:
        CFBundleDisplayName: Coastal
        UILaunchScreen: {}
        UIApplicationSceneManifest:
          UIApplicationSupportsMultipleScenes: false
        NSCameraUsageDescription: Coastal uses the camera to photograph marine life you report.
        NSPhotoLibraryUsageDescription: Coastal attaches photos from your library to sighting reports.
        NSLocationWhenInUseUsageDescription: Coastal records where a sighting was observed.
    settings:
      base:
        PRODUCT_BUNDLE_IDENTIFIER: com.greenbird.Coastal
        MARKETING_VERSION: "0.1.0"
        CURRENT_PROJECT_VERSION: "1"
        GENERATE_INFOPLIST_FILE: NO
        SWIFT_VERSION: "5.0"
        TARGETED_DEVICE_FAMILY: "1"
  CoastalTests:
    type: bundle.unit-test
    platform: iOS
    sources:
      - path: CoastalTests
    dependencies:
      - target: Coastal
      - package: CoastalCore
        product: CoastalCore
    settings:
      base:
        GENERATE_INFOPLIST_FILE: YES
        PRODUCT_BUNDLE_IDENTIFIER: com.greenbird.CoastalTests
        SWIFT_VERSION: "5.0"
schemes:
  Coastal:
    build:
      targets:
        Coastal: all
        CoastalTests: [test]
    test:
      targets:
        - CoastalTests
```

- [ ] **Step 3: Write the minimal app entry**

Create `Coastal/App/CoastalApp.swift`:

```swift
import SwiftUI

@main
struct CoastalApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}
```

Create `Coastal/App/RootView.swift` (temporary placeholder; replaced in Task 7):

```swift
import SwiftUI

struct RootView: View {
    var body: some View {
        Text("Coastal")
    }
}
```

- [ ] **Step 4: Write the test-harness smoke test**

Create `CoastalTests/SmokeTests.swift`:

```swift
import XCTest
import CoastalCore
@testable import Coastal

final class SmokeTests: XCTestCase {
    func testCoastalCoreIsLinked() throws {
        let bundle = try ContentBundle.loadBundled()
        XCTAssertFalse(bundle.species.isEmpty)
    }
}
```

- [ ] **Step 5: Generate the project**

Run: `xcodegen generate`
Expected: `Created project at .../Coastal.xcodeproj`.

- [ ] **Step 6: Build for the simulator**

Run: `xcodebuild -project Coastal.xcodeproj -scheme Coastal -destination 'platform=iOS Simulator,name=iPhone 16' build`
Expected: `** BUILD SUCCEEDED **`.

- [ ] **Step 7: Run the test target**

Run: `xcodebuild test -project Coastal.xcodeproj -scheme Coastal -destination 'platform=iOS Simulator,name=iPhone 16'`
Expected: `** TEST SUCCEEDED **`, `SmokeTests` green (1 test).

- [ ] **Step 8: Commit**

```bash
git add project.yml .gitignore Coastal/App/CoastalApp.swift Coastal/App/RootView.swift CoastalTests/SmokeTests.swift
git commit -m "feat: scaffold Coastal app target via XcodeGen with CoastalCore dependency"
```

---

### Task 2: Add the hex-color parser (TDD)

**Files:**
- Create: `Coastal/DesignSystem/Color+Hex.swift`
- Create: `CoastalTests/ColorHexTests.swift`

- [ ] **Step 1: Write the failing test**

Create `CoastalTests/ColorHexTests.swift`:

```swift
import XCTest
import SwiftUI
@testable import Coastal

final class ColorHexTests: XCTestCase {
    func testParsesOceanTeal() {
        let c = Color.rgbComponents(hex: "#1b7a8c")
        XCTAssertEqual(c.red, Double(0x1b) / 255, accuracy: 0.001)
        XCTAssertEqual(c.green, Double(0x7a) / 255, accuracy: 0.001)
        XCTAssertEqual(c.blue, Double(0x8c) / 255, accuracy: 0.001)
    }

    func testLeadingHashIsOptional() {
        let withHash = Color.rgbComponents(hex: "#3fa34d")
        let without = Color.rgbComponents(hex: "3fa34d")
        XCTAssertEqual(withHash.red, without.red, accuracy: 0.0001)
        XCTAssertEqual(withHash.green, without.green, accuracy: 0.0001)
        XCTAssertEqual(withHash.blue, without.blue, accuracy: 0.0001)
    }

    func testParsesWhite() {
        let c = Color.rgbComponents(hex: "#ffffff")
        XCTAssertEqual(c.red, 1.0, accuracy: 0.0001)
        XCTAssertEqual(c.green, 1.0, accuracy: 0.0001)
        XCTAssertEqual(c.blue, 1.0, accuracy: 0.0001)
    }
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `xcodebuild test -project Coastal.xcodeproj -scheme Coastal -destination 'platform=iOS Simulator,name=iPhone 16' -only-testing:CoastalTests/ColorHexTests`
Expected: BUILD FAILURE — `type 'Color' has no member 'rgbComponents'`.

- [ ] **Step 3: Implement the parser**

Create `Coastal/DesignSystem/Color+Hex.swift`:

```swift
import SwiftUI

extension Color {
    /// Parses a 6-digit RGB hex string ("#1b7a8c" or "1b7a8c") into sRGB
    /// components in the 0...1 range. Unparseable input yields black.
    static func rgbComponents(hex: String) -> (red: Double, green: Double, blue: Double) {
        var string = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if string.hasPrefix("#") { string.removeFirst() }
        var value: UInt64 = 0
        Scanner(string: string).scanHexInt64(&value)
        let red = Double((value & 0xFF0000) >> 16) / 255
        let green = Double((value & 0x00FF00) >> 8) / 255
        let blue = Double(value & 0x0000FF) / 255
        return (red, green, blue)
    }

    /// Creates an sRGB color from a 6-digit hex string.
    init(hex: String) {
        let c = Color.rgbComponents(hex: hex)
        self = Color(.sRGB, red: c.red, green: c.green, blue: c.blue, opacity: 1)
    }
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `xcodebuild test -project Coastal.xcodeproj -scheme Coastal -destination 'platform=iOS Simulator,name=iPhone 16' -only-testing:CoastalTests/ColorHexTests`
Expected: `** TEST SUCCEEDED **`, 3 tests.

- [ ] **Step 5: Commit**

```bash
git add Coastal/DesignSystem/Color+Hex.swift CoastalTests/ColorHexTests.swift
git commit -m "feat: add Color(hex:) parser for the design system"
```

---

### Task 3: Add the beach theme and typography

**Files:**
- Create: `Coastal/DesignSystem/Theme.swift`

(No new test file — the underlying parser is covered in Task 2; this task wires named constants and is verified by a build.)

- [ ] **Step 1: Implement `Theme` and `AppFont`**

Create `Coastal/DesignSystem/Theme.swift`:

```swift
import SwiftUI
import CoastalCore

/// The beach palette, defined once and applied across all sections.
enum Theme {
    // Surfaces & brand
    static let sand = Color(hex: "#f4ecd8")
    static let oceanTeal = Color(hex: "#1b7a8c")
    static let conservationGreen = Color(hex: "#3fa34d")

    // Urgency framing (driven by UrgencyLevel)
    static let urgent = Color(hex: "#c0392b")
    static let caution = Color(hex: "#d4a017")
    static let info = oceanTeal

    /// Maps an expert protocol's urgency to its banner color.
    static func color(for urgency: UrgencyLevel) -> Color {
        switch urgency {
        case .urgent: return urgent
        case .caution: return caution
        case .info: return info
        }
    }
}

/// Shared rounded typography scale.
enum AppFont {
    static let largeTitle = Font.system(.largeTitle, design: .rounded).weight(.bold)
    static let title = Font.system(.title2, design: .rounded).weight(.semibold)
    static let body = Font.system(.body, design: .rounded)
    static let caption = Font.system(.caption, design: .rounded)
}
```

- [ ] **Step 2: Regenerate and build**

Run: `xcodegen generate && xcodebuild -project Coastal.xcodeproj -scheme Coastal -destination 'platform=iOS Simulator,name=iPhone 16' build`
Expected: `** BUILD SUCCEEDED **`.

- [ ] **Step 3: Commit**

```bash
git add Coastal/DesignSystem/Theme.swift
git commit -m "feat: add beach Theme palette and AppFont typography"
```

---

### Task 4: Add the SwiftData `SightingRecord` wrapper (TDD)

**Files:**
- Create: `Coastal/Persistence/SightingRecord.swift`
- Create: `CoastalTests/PersistenceMappingTests.swift`

- [ ] **Step 1: Write the failing test**

Create `CoastalTests/PersistenceMappingTests.swift`:

```swift
import XCTest
import SwiftData
import CoastalCore
@testable import Coastal

final class PersistenceMappingTests: XCTestCase {
    func testSightingRoundTrip() {
        let original = Sighting(
            speciesID: "loggerhead",
            condition: .nesting,
            notes: "Two fresh crawls near the dune line.",
            latitude: 25.71,
            longitude: -80.16,
            photoFilenames: ["a.jpg", "b.jpg"],
            shownProtocolID: "loggerhead-nesting",
            syncStatus: .pending
        )
        let restored = SightingRecord(from: original).toValue()
        XCTAssertEqual(restored, original)
    }

    func testSightingInsertAndFetch() throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: SightingRecord.self, configurations: config)
        let context = ModelContext(container)
        context.insert(SightingRecord(from: Sighting(
            speciesID: "manatee", condition: .injured, notes: "Boat strike"
        )))
        try context.save()
        let fetched = try context.fetch(FetchDescriptor<SightingRecord>())
        XCTAssertEqual(fetched.count, 1)
        XCTAssertEqual(fetched.first?.toValue().speciesID, "manatee")
        XCTAssertEqual(fetched.first?.toValue().condition, .injured)
    }
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `xcodebuild test -project Coastal.xcodeproj -scheme Coastal -destination 'platform=iOS Simulator,name=iPhone 16' -only-testing:CoastalTests/PersistenceMappingTests`
Expected: BUILD FAILURE — `cannot find 'SightingRecord' in scope`.

- [ ] **Step 3: Implement the wrapper**

Create `Coastal/Persistence/SightingRecord.swift`:

```swift
import Foundation
import SwiftData
import CoastalCore

/// SwiftData persistence wrapper for the canonical `CoastalCore.Sighting`.
/// Enums are stored as their raw-value strings; `init(from:)` / `toValue()`
/// keep the value type authoritative.
@Model
final class SightingRecord {
    @Attribute(.unique) var id: UUID
    var speciesID: String?
    var conditionRaw: String
    var notes: String
    var latitude: Double?
    var longitude: Double?
    var timestamp: Date
    var photoFilenames: [String]
    var shownProtocolID: String?
    var syncStatusRaw: String

    init(from sighting: Sighting) {
        id = sighting.id
        speciesID = sighting.speciesID
        conditionRaw = sighting.condition.rawValue
        notes = sighting.notes
        latitude = sighting.latitude
        longitude = sighting.longitude
        timestamp = sighting.timestamp
        photoFilenames = sighting.photoFilenames
        shownProtocolID = sighting.shownProtocolID
        syncStatusRaw = sighting.syncStatus.rawValue
    }

    func toValue() -> Sighting {
        Sighting(
            id: id,
            speciesID: speciesID,
            condition: Condition(rawValue: conditionRaw) ?? .unknown,
            notes: notes,
            latitude: latitude,
            longitude: longitude,
            timestamp: timestamp,
            photoFilenames: photoFilenames,
            shownProtocolID: shownProtocolID,
            syncStatus: SyncStatus(rawValue: syncStatusRaw) ?? .pending
        )
    }
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `xcodebuild test -project Coastal.xcodeproj -scheme Coastal -destination 'platform=iOS Simulator,name=iPhone 16' -only-testing:CoastalTests/PersistenceMappingTests`
Expected: `** TEST SUCCEEDED **`, 2 tests.

- [ ] **Step 5: Commit**

```bash
git add Coastal/Persistence/SightingRecord.swift CoastalTests/PersistenceMappingTests.swift
git commit -m "feat: add SightingRecord SwiftData wrapper with value-type mapping"
```

---

### Task 5: Add the `VolunteerTaskRecord` and `UserProfileRecord` wrappers (TDD)

**Files:**
- Create: `Coastal/Persistence/VolunteerTaskRecord.swift`
- Create: `Coastal/Persistence/UserProfileRecord.swift`
- Modify: `CoastalTests/PersistenceMappingTests.swift`

- [ ] **Step 1: Add the failing tests**

Add these two methods inside the `PersistenceMappingTests` class in `CoastalTests/PersistenceMappingTests.swift` (before the closing brace):

```swift
    func testVolunteerTaskRoundTrip() {
        let original = SampleData.tasks[0]
        let restored = VolunteerTaskRecord(from: original).toValue()
        XCTAssertEqual(restored, original)
    }

    func testUserProfileRoundTrip() {
        let original = SampleData.profile
        let restored = UserProfileRecord(from: original).toValue()
        XCTAssertEqual(restored, original)
    }
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `xcodebuild test -project Coastal.xcodeproj -scheme Coastal -destination 'platform=iOS Simulator,name=iPhone 16' -only-testing:CoastalTests/PersistenceMappingTests`
Expected: BUILD FAILURE — `cannot find 'VolunteerTaskRecord' in scope` (and `UserProfileRecord`).

- [ ] **Step 3: Implement `VolunteerTaskRecord`**

Create `Coastal/Persistence/VolunteerTaskRecord.swift`:

```swift
import Foundation
import SwiftData
import CoastalCore

/// SwiftData wrapper for `CoastalCore.VolunteerTask` (assigned tasks, cached
/// locally so the dashboard works offline).
@Model
final class VolunteerTaskRecord {
    @Attribute(.unique) var id: UUID
    var title: String
    var detail: String
    var dueDate: Date
    var locationName: String
    var latitude: Double?
    var longitude: Double?
    var kindRaw: String
    var statusRaw: String
    var assignedToUserID: UUID

    init(from task: VolunteerTask) {
        id = task.id
        title = task.title
        detail = task.detail
        dueDate = task.dueDate
        locationName = task.locationName
        latitude = task.latitude
        longitude = task.longitude
        kindRaw = task.kind.rawValue
        statusRaw = task.status.rawValue
        assignedToUserID = task.assignedToUserID
    }

    func toValue() -> VolunteerTask {
        VolunteerTask(
            id: id,
            title: title,
            detail: detail,
            dueDate: dueDate,
            locationName: locationName,
            latitude: latitude,
            longitude: longitude,
            kind: TaskKind(rawValue: kindRaw) ?? .general,
            status: TaskStatus(rawValue: statusRaw) ?? .pending,
            assignedToUserID: assignedToUserID
        )
    }
}
```

- [ ] **Step 4: Implement `UserProfileRecord`**

Create `Coastal/Persistence/UserProfileRecord.swift`:

```swift
import Foundation
import SwiftData
import CoastalCore

/// SwiftData wrapper for `CoastalCore.UserProfile` (cached so the app works
/// offline after first sign-in).
@Model
final class UserProfileRecord {
    @Attribute(.unique) var id: UUID
    var displayName: String
    var email: String
    var organizationName: String
    var roleRaw: String

    init(from profile: UserProfile) {
        id = profile.id
        displayName = profile.displayName
        email = profile.email
        organizationName = profile.organizationName
        roleRaw = profile.role.rawValue
    }

    func toValue() -> UserProfile {
        UserProfile(
            id: id,
            displayName: displayName,
            email: email,
            organizationName: organizationName,
            role: VolunteerRole(rawValue: roleRaw) ?? .volunteer
        )
    }
}
```

- [ ] **Step 5: Run tests to verify they pass**

Run: `xcodebuild test -project Coastal.xcodeproj -scheme Coastal -destination 'platform=iOS Simulator,name=iPhone 16' -only-testing:CoastalTests/PersistenceMappingTests`
Expected: `** TEST SUCCEEDED **`, 4 tests.

- [ ] **Step 6: Commit**

```bash
git add Coastal/Persistence/VolunteerTaskRecord.swift Coastal/Persistence/UserProfileRecord.swift CoastalTests/PersistenceMappingTests.swift
git commit -m "feat: add VolunteerTaskRecord and UserProfileRecord SwiftData wrappers"
```

---

### Task 6: Add the provider environment seam (TDD)

Place the backend-seam providers and bundled content into the SwiftUI environment so screens reach them uniformly. Defaults are the Plan-1 stubs; Plan 3 injects Supabase implementations at the root with no screen change.

**Files:**
- Create: `Coastal/Environment/AppEnvironment.swift`
- Create: `CoastalTests/AppEnvironmentTests.swift`

- [ ] **Step 1: Write the failing test**

Create `CoastalTests/AppEnvironmentTests.swift`:

```swift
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
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `xcodebuild test -project Coastal.xcodeproj -scheme Coastal -destination 'platform=iOS Simulator,name=iPhone 16' -only-testing:CoastalTests/AppEnvironmentTests`
Expected: BUILD FAILURE — `value of type 'EnvironmentValues' has no member 'authProvider'`.

- [ ] **Step 3: Implement the environment keys**

Create `Coastal/Environment/AppEnvironment.swift`:

```swift
import SwiftUI
import CoastalCore

private struct AuthProviderKey: EnvironmentKey {
    static let defaultValue: any AuthProvider = StubAuthProvider()
}

private struct ProfileProviderKey: EnvironmentKey {
    static let defaultValue: any ProfileProvider = StubProfileProvider()
}

private struct ContentBundleKey: EnvironmentKey {
    static let defaultValue: ContentBundle =
        (try? ContentBundle.loadBundled()) ?? ContentBundle(species: [], protocols: [])
}

extension EnvironmentValues {
    /// Sign-in / session seam. Stub now, Supabase in Plan 3.
    var authProvider: any AuthProvider {
        get { self[AuthProviderKey.self] }
        set { self[AuthProviderKey.self] = newValue }
    }

    /// Profile + assigned-tasks seam. Stub now, Supabase in Plan 3.
    var profileProvider: any ProfileProvider {
        get { self[ProfileProviderKey.self] }
        set { self[ProfileProviderKey.self] = newValue }
    }

    /// Bundled reference content (species + expert protocols).
    var contentBundle: ContentBundle {
        get { self[ContentBundleKey.self] }
        set { self[ContentBundleKey.self] = newValue }
    }
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `xcodebuild test -project Coastal.xcodeproj -scheme Coastal -destination 'platform=iOS Simulator,name=iPhone 16' -only-testing:CoastalTests/AppEnvironmentTests`
Expected: `** TEST SUCCEEDED **`, 3 tests.

- [ ] **Step 5: Commit**

```bash
git add Coastal/Environment/AppEnvironment.swift CoastalTests/AppEnvironmentTests.swift
git commit -m "feat: add provider + content-bundle SwiftUI environment seam"
```

---

### Task 7: Build the placeholder screens and the tab-dock navigation shell

Replace the temporary `RootView` with the real five-tab dock, add the placeholder feature screens and the Settings sheet, and wire the `ModelContainer`. Screens are intentionally minimal this round; Plan 3 fills them in.

**Files:**
- Create: `Coastal/Features/Shared/PlaceholderScreen.swift`
- Create: `Coastal/Features/Dashboard/DashboardView.swift`
- Create: `Coastal/Features/Encyclopedia/EncyclopediaView.swift`
- Create: `Coastal/Features/Report/ReportView.swift`
- Create: `Coastal/Features/Assistant/AssistantView.swift`
- Create: `Coastal/Features/Sightings/SightingsView.swift`
- Create: `Coastal/Features/Settings/SettingsView.swift`
- Modify: `Coastal/App/RootView.swift`
- Modify: `Coastal/App/CoastalApp.swift`

- [ ] **Step 1: Create the reusable placeholder view**

Create `Coastal/Features/Shared/PlaceholderScreen.swift`:

```swift
import SwiftUI

/// A themed "coming soon" screen used by every section until Plan 3 fills it in.
struct PlaceholderScreen: View {
    let title: String
    let systemImage: String
    let message: String

    var body: some View {
        ZStack {
            Theme.sand.ignoresSafeArea()
            VStack(spacing: 16) {
                Image(systemName: systemImage)
                    .font(.system(size: 52))
                    .foregroundStyle(Theme.oceanTeal)
                Text(title)
                    .font(AppFont.title)
                    .foregroundStyle(.primary)
                Text(message)
                    .font(AppFont.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding(32)
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}
```

- [ ] **Step 2: Create the Settings screen**

Create `Coastal/Features/Settings/SettingsView.swift`:

```swift
import SwiftUI
import CoastalCore

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.contentBundle) private var contentBundle

    var body: some View {
        NavigationStack {
            List {
                Section("Offline content") {
                    LabeledContent("Species entries", value: "\(contentBundle.species.count)")
                    LabeledContent("Expert protocols", value: "\(contentBundle.protocols.count)")
                }
                Section("About") {
                    LabeledContent("App", value: "Coastal 0.1.0")
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
```

- [ ] **Step 3: Create the Dashboard screen (hosts the Settings toolbar)**

Create `Coastal/Features/Dashboard/DashboardView.swift`:

```swift
import SwiftUI

struct DashboardView: View {
    @State private var showSettings = false

    var body: some View {
        PlaceholderScreen(
            title: "Home",
            systemImage: "house.fill",
            message: "Your assigned tasks and a quick way to report a sighting will appear here."
        )
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showSettings = true
                } label: {
                    Image(systemName: "gearshape.fill")
                }
                .accessibilityLabel("Settings")
            }
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
    }
}
```

- [ ] **Step 4: Create the remaining four placeholder screens**

Create `Coastal/Features/Encyclopedia/EncyclopediaView.swift`:

```swift
import SwiftUI

struct EncyclopediaView: View {
    @Environment(\.contentBundle) private var contentBundle

    var body: some View {
        PlaceholderScreen(
            title: "Guide",
            systemImage: "book.fill",
            message: "Browse \(contentBundle.species.count) South Florida species. Detail pages arrive in Plan 3."
        )
    }
}
```

Create `Coastal/Features/Report/ReportView.swift`:

```swift
import SwiftUI

struct ReportView: View {
    var body: some View {
        PlaceholderScreen(
            title: "Report",
            systemImage: "plus.circle.fill",
            message: "The capture → identify → assess → what-to-do → save flow lands in Plan 3."
        )
    }
}
```

Create `Coastal/Features/Assistant/AssistantView.swift`:

```swift
import SwiftUI

struct AssistantView: View {
    var body: some View {
        PlaceholderScreen(
            title: "Assistant",
            systemImage: "bubble.left.and.bubble.right.fill",
            message: "An identification helper that points to expert protocols — never AI-generated care advice."
        )
    }
}
```

Create `Coastal/Features/Sightings/SightingsView.swift`:

```swift
import SwiftUI

struct SightingsView: View {
    var body: some View {
        PlaceholderScreen(
            title: "Log",
            systemImage: "list.bullet.rectangle.fill",
            message: "Your saved reports, with pending/synced badges, will be listed here."
        )
    }
}
```

- [ ] **Step 5: Replace `RootView` with the tab dock**

Replace the entire contents of `Coastal/App/RootView.swift`:

```swift
import SwiftUI

/// The five-tab dock. Settings is reached from the Home toolbar, not a dock slot.
struct RootView: View {
    var body: some View {
        TabView {
            NavigationStack { DashboardView() }
                .tabItem { Label("Home", systemImage: "house.fill") }

            NavigationStack { EncyclopediaView() }
                .tabItem { Label("Guide", systemImage: "book.fill") }

            NavigationStack { ReportView() }
                .tabItem { Label("Report", systemImage: "plus.circle.fill") }

            NavigationStack { AssistantView() }
                .tabItem { Label("Assistant", systemImage: "bubble.left.and.bubble.right.fill") }

            NavigationStack { SightingsView() }
                .tabItem { Label("Log", systemImage: "list.bullet.rectangle.fill") }
        }
        .tint(Theme.oceanTeal)
    }
}
```

- [ ] **Step 6: Wire the `ModelContainer` in the app entry**

Replace the entire contents of `Coastal/App/CoastalApp.swift`:

```swift
import SwiftUI
import SwiftData

@main
struct CoastalApp: App {
    let modelContainer: ModelContainer

    init() {
        do {
            modelContainer = try ModelContainer(
                for: SightingRecord.self,
                VolunteerTaskRecord.self,
                UserProfileRecord.self
            )
        } catch {
            fatalError("Failed to create the SwiftData ModelContainer: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(modelContainer)
    }
}
```

- [ ] **Step 7: Regenerate, build, and test**

Run: `xcodegen generate && xcodebuild test -project Coastal.xcodeproj -scheme Coastal -destination 'platform=iOS Simulator,name=iPhone 16'`
Expected: `** TEST SUCCEEDED **` — all suites green (SmokeTests, ColorHexTests, PersistenceMappingTests, AppEnvironmentTests).

- [ ] **Step 8: Commit**

```bash
git add Coastal/Features Coastal/App/RootView.swift Coastal/App/CoastalApp.swift
git commit -m "feat: add tab-dock shell, placeholder screens, Settings sheet, SwiftData container"
```

---

### Task 8: Whole-app verification (build, test, run in the simulator)

- [ ] **Step 1: Clean full build**

Run: `xcodebuild -project Coastal.xcodeproj -scheme Coastal -destination 'platform=iOS Simulator,name=iPhone 16' clean build`
Expected: `** BUILD SUCCEEDED **`.

- [ ] **Step 2: Full test suite**

Run: `xcodebuild test -project Coastal.xcodeproj -scheme Coastal -destination 'platform=iOS Simulator,name=iPhone 16'`
Expected: `** TEST SUCCEEDED **` — all four test suites pass.

- [ ] **Step 3: Confirm the CoastalCore package is still independently green**

Run: `cd CoastalCore && swift test && swift run CoastalCoreSpecs`
Expected: `Executed 18 tests, 0 failures` and `✅ All specs passed (44 checks)`. Then `cd ..`.

- [ ] **Step 4: Launch the app in the simulator (manual smoke)**

```bash
xcrun simctl boot "iPhone 16" 2>/dev/null || true
open -a Simulator
APP_PATH=$(xcodebuild -project Coastal.xcodeproj -scheme Coastal -destination 'platform=iOS Simulator,name=iPhone 16' -showBuildSettings 2>/dev/null | awk -F' = ' '/ TARGET_BUILD_DIR / {d=$2} / FULL_PRODUCT_NAME / {p=$2} END {print d"/"p}')
xcrun simctl install "iPhone 16" "$APP_PATH"
xcrun simctl launch "iPhone 16" com.greenbird.Coastal
```

Expected: the app opens to the sand-colored **Home** placeholder with the five-tab dock (Home / Guide / Report / Assistant / Log) tinted ocean-teal, and the gear icon in the Home nav bar presents Settings showing the bundled species/protocol counts.

- [ ] **Step 5: Final status check**

Run: `git status`
Expected: working tree clean (all task commits already made). If anything is uncommitted, commit it:

```bash
git add -A && git commit -m "chore: finalize Coastal app shell (Plan 2)"
```

---

## Self-Review

**Spec coverage** (against `2026-06-13-coastal-ios-app-design.md` → "Architecture" / "Sections & Screens" / "Design System"):
- New Xcode project `Coastal`, SwiftUI app lifecycle, iOS 17 target, depends on local `CoastalCore` → Task 1. ✓
- Navigation shell: `TabView` dock with five tabs (Home, Guide, Report +, Assistant, Log); Settings as a toolbar item, not a dock slot → Task 7 (RootView + DashboardView toolbar/sheet). ✓
- Provider seams injected via the SwiftUI environment (`AuthProvider`, `ProfileProvider`), reusing `ContentBundle`; stub defaults, Supabase later → Task 6. ✓
- Local persistence (SwiftData) with thin `@Model` wrappers for `Sighting`, `VolunteerTask`, `UserProfile` and explicit map-to/from-value conversions, keeping the structs canonical → Tasks 4–5, container wired in Task 7. ✓
- Design system: sand / ocean-teal / conservation-green + urgency colors, defined once, plus typography → Tasks 2–3. ✓
- Feature modules each a folder with a SwiftUI view (placeholders this round; `@Observable` view models + real content are Plan 3) → Task 7. ✓
- Offline-first: every screen reads local data; the only backend touch points are the provider protocols, defaulted to local stubs → Task 6 defaults. ✓
- Correctly deferred to Plan 3 (per spec): real screen content, `@Observable` view models, device services (PhotosPicker/camera, CoreLocation), the `SpeciesClassifier` wiring in the Report flow, the static Assistant content, and Supabase provider implementations.

**Placeholder scan:** No TBD/TODO. Every code step shows complete file contents; every run step shows the exact command and the expected output string. (The on-screen "Plan 3" wording in placeholder copy is intentional product text, not a plan placeholder.) ✓

**Type consistency:** `SightingRecord`/`VolunteerTaskRecord`/`UserProfileRecord` each expose `init(from:)` + `toValue()` and are listed identically in the `ModelContainer(for:)` call (Task 7) and the tests (Tasks 4–5). Enum raw-value storage uses the real `CoastalCore` cases (`Condition`, `SyncStatus`, `TaskKind`, `TaskStatus`, `VolunteerRole`) and their existing `init?(rawValue:)`. `Color.rgbComponents(hex:)` / `Color(hex:)` defined in Task 2 are consumed by `Theme` in Task 3. `EnvironmentValues.authProvider`/`.profileProvider`/`.contentBundle` defined in Task 6 are consumed by `SettingsView`/`EncyclopediaView` in Task 7. Bundle identifier `com.greenbird.Coastal` matches between `project.yml` (Task 1) and the launch command (Task 8). The five `tabItem` labels match the five `PlaceholderScreen` titles. ✓

---

## Next plan (not in this document)

- **Plan 3 — Screens:** flesh out each section with real content and `@Observable` view models — Dashboard (greeting + today's tasks from `ProfileProvider`, pending-sync summary, "Report a sighting"), Encyclopedia (list + detail, Coral featured), the 4-step Report flow (capture → identify with `SpeciesClassifier` seam → assess → `ProtocolSelector` what-to-do → save into SwiftData + `SyncQueue`), the static Assistant, My Sightings (pending/synced badges), and Settings/profile detail — plus device services (PhotosPicker/camera, CoreLocation with manual fallback). Then **Plan 4 (was Plan 3 in older numbering) — Supabase backend** behind the same provider protocols.
```