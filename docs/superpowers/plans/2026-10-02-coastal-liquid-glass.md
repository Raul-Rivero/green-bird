# Coastal Liquid Glass Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Adopt real Liquid Glass on Coastal's system chrome and floating controls. Content cards and badges stay solid.

**Architecture:** Raise the deployment target to iOS 26 so the SDK's automatic glass applies to the tab bar and nav bars. Then convert the custom controls by hand: the Report step bar, the category chips, and the prominent buttons. Each converted control uses the SwiftUI glass APIs (`glassEffect`, `GlassEffectContainer`, `.glass` / `.glassProminent` button styles). No new abstractions except one shared `GlassChip`, which replaces two duplicated chip functions.

**Tech Stack:** SwiftUI (iOS 26+ APIs), XcodeGen, Xcode 27 / iOS 27 SDK, XCTest.

**Spec:** `docs/superpowers/specs/2026-10-02-coastal-liquid-glass-design.md`

## Global Constraints

- Deployment target: iOS `"26.0"` (app and test targets via `options.deploymentTarget`).
- `CoastalCore` and `CoastalSupabase` package platform minimums are **not** changed.
- Glass goes on the controls layer only. `Card`, `UrgencyBadge`, the `AssessStepView` condition rows, and `Theme` stay unchanged.
- Keep the existing tints: `Theme.oceanTeal`, `Theme.conservationGreen`, `Theme.color(for:)`.
- iPhone only. No iPad work.
- **Build/test command.** `xcode-select` on this machine points at Command Line Tools, so every `xcodebuild` call in this plan sets `DEVELOPER_DIR` explicitly:
  ```
  DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild -project Coastal.xcodeproj -scheme Coastal -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.0' test 2>&1 | tail -25
  ```
  Run it from `/Users/raulriveromartinez/green-bird`. This plan calls it **TEST_CMD**.

## Review Focus

1. **Disabled Next button** (Identify step with no species picked): it must still read as visibly disabled on glass, not as a tappable green button.
2. **Dark mode over the sand background.** `Theme.sand` is a fixed light hex and doesn't change in dark mode, so unselected chip text and `.glass` button labels must stay legible on sand in dark mode.
3. **Reduce Transparency / Increase Contrast** (Settings → Accessibility): glass should fall back to frosted or opaque surfaces, and every control should stay visible.
4. **Report step bar vs. content.** The last row of the Identify list and of the What-to-do step must scroll fully above the floating buttons. The buttons must not cover content at rest.
5. **Tab bar minimize during the Report flow.** When the tab bar shrinks on scroll, the floating Back/Next buttons must stay reachable and must not collide with the minimized tab bar.

Items 1–5 are checked by screenshot in Task 5, Step 2. Glass rendering can't be asserted in XCTest.

---

## File Structure

| File | Change | Responsibility |
|---|---|---|
| `project.yml` | Modify | Deployment target 26.0 |
| `Coastal/Features/Shared/GlassChip.swift` | Create | The one glass category chip used in two screens |
| `CoastalTests/GlassChipTests.swift` | Create | Chip behavior (action fires, state stored) |
| `Coastal/Features/Encyclopedia/EncyclopediaView.swift` | Modify | Use `GlassChip`, drop private `chip()` |
| `Coastal/Features/Report/IdentifyStepView.swift` | Modify | Use `GlassChip`, drop private `chip()` |
| `Coastal/Features/Report/ReportView.swift` | Modify | Floating glass Back/Next bar |
| `Coastal/App/RootView.swift` | Modify | Tab bar minimizes on scroll |
| `SignInView`, `DashboardView`, `SaveConfirmationView`, `ProtocolDetailView` | Modify | `.borderedProminent` → `.glassProminent` |

---

### Task 1: Raise the deployment target to iOS 26 and run the suite on iOS 27

**Files:**
- Modify: `project.yml:4-5`
- Regenerated: `Coastal.xcodeproj` (by `xcodegen`)

**Interfaces:**
- Produces: an app target with iOS 26 APIs available without `#available` checks. All later tasks rely on this.

- [ ] **Step 1: Confirm the baseline suite passes on the iOS 27 simulator before changing anything**

Run: TEST_CMD
Expected: `** TEST SUCCEEDED **`. If it fails, stop and report. The failure predates this work.

- [ ] **Step 2: Edit `project.yml`**

Change:
```yaml
  deploymentTarget:
    iOS: "17.0"
```
to:
```yaml
  deploymentTarget:
    iOS: "26.0"
```

- [ ] **Step 3: Regenerate the project and verify the setting landed**

Run:
```bash
cd /Users/raulriveromartinez/green-bird && xcodegen generate && grep -c "IPHONEOS_DEPLOYMENT_TARGET = 26.0" Coastal.xcodeproj/project.pbxproj
```
Expected: `Created project at ...`, then a count ≥ 2 (Debug + Release for the app, plus the test target).

- [ ] **Step 4: Run the suite**

Run: TEST_CMD
Expected: `** TEST SUCCEEDED **`. Deprecation warnings about pre-26 APIs are acceptable. Errors are not.

- [ ] **Step 5: Commit**

```bash
git add project.yml Coastal.xcodeproj
git commit -m "build: raise deployment target to iOS 26 for Liquid Glass"
```

---

### Task 2: Shared `GlassChip` used by the Field Guide and the Identify step

**Files:**
- Create: `Coastal/Features/Shared/GlassChip.swift`
- Create: `CoastalTests/GlassChipTests.swift`
- Modify: `Coastal/Features/Encyclopedia/EncyclopediaView.swift` (`categoryChips` and private `chip(...)`)
- Modify: `Coastal/Features/Report/IdentifyStepView.swift` (chip row and private `chip(...)`)

**Interfaces:**
- Consumes: iOS 26 target (Task 1).
- Produces: `struct GlassChip: View { let title: String; let isSelected: Bool; let action: () -> Void }`

- [ ] **Step 1: Write the failing test**

`CoastalTests/GlassChipTests.swift`:
```swift
import XCTest
@testable import Coastal

final class GlassChipTests: XCTestCase {
    func testStoresTitleAndSelection() {
        let chip = GlassChip(title: "Turtles", isSelected: true) {}
        XCTAssertEqual(chip.title, "Turtles")
        XCTAssertTrue(chip.isSelected)
    }

    func testActionFires() {
        var tapped = 0
        let chip = GlassChip(title: "All", isSelected: false) { tapped += 1 }
        chip.action()
        XCTAssertEqual(tapped, 1)
    }
}
```

- [ ] **Step 2: Regenerate (new files) and run to verify it fails**

Run: `cd /Users/raulriveromartinez/green-bird && xcodegen generate` then TEST_CMD
Expected: build FAILS with `cannot find 'GlassChip' in scope`.

- [ ] **Step 3: Create `GlassChip`**

`Coastal/Features/Shared/GlassChip.swift`:
```swift
import SwiftUI

/// A Liquid Glass category filter chip; selected chips are tinted ocean teal.
struct GlassChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(AppFont.caption.weight(.semibold))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .foregroundStyle(isSelected ? Color.white : Color.primary)
        }
        .buttonStyle(.plain)
        .glassEffect(isSelected ? .regular.tint(Theme.oceanTeal).interactive() : .regular.interactive(),
                     in: .capsule)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
```

- [ ] **Step 4: Use it in `EncyclopediaView`**

Replace the whole `categoryChips` property and delete the private `chip(title:isSelected:action:)` function with:
```swift
    private var categoryChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            GlassEffectContainer(spacing: 8) {
                HStack(spacing: 8) {
                    GlassChip(title: "All", isSelected: model.selectedCategory == nil) {
                        model.selectedCategory = nil
                    }
                    ForEach(model.availableCategories, id: \.self) { cat in
                        GlassChip(title: Theme.displayName(for: cat),
                                  isSelected: model.selectedCategory == cat) {
                            model.selectedCategory = cat
                        }
                    }
                }
            }
        }
    }
```

- [ ] **Step 5: Use it in `IdentifyStepView`**

Replace the horizontal `ScrollView { HStack { chip... } }` block at the top of `body` with:
```swift
            ScrollView(.horizontal, showsIndicators: false) {
                GlassEffectContainer(spacing: 8) {
                    HStack(spacing: 8) {
                        GlassChip(title: "All", isSelected: category == nil) { category = nil }
                        ForEach(presentCategories, id: \.self) { cat in
                            GlassChip(title: Theme.displayName(for: cat), isSelected: category == cat) {
                                category = cat
                            }
                        }
                    }
                    .padding(.horizontal)
                }
            }
            .padding(.vertical, 8)
```
Delete the private `chip(title:isSelected:action:)` function at the bottom of the file.

- [ ] **Step 6: Run the suite**

Run: TEST_CMD
Expected: `** TEST SUCCEEDED **`, including `GlassChipTests` (2 tests).

- [ ] **Step 7: Commit**

```bash
git add Coastal/Features/Shared/GlassChip.swift CoastalTests/GlassChipTests.swift \
  Coastal/Features/Encyclopedia/EncyclopediaView.swift Coastal/Features/Report/IdentifyStepView.swift Coastal.xcodeproj
git commit -m "feat: Liquid Glass category chips shared by Field Guide and Identify"
```

---

### Task 3: Floating glass Back/Next bar in the Report flow

**Files:**
- Modify: `Coastal/Features/Report/ReportView.swift` (`navBar`, around lines 51-65)

**Interfaces:**
- Consumes: iOS 26 target (Task 1). Existing `back()`, `next()`, `canAdvance`, `model.step`.
- Produces: nothing new. `navBar` stays a private computed property used by `.safeAreaInset(edge: .bottom)`.

- [ ] **Step 1: Replace `navBar`**

```swift
    private var navBar: some View {
        GlassEffectContainer(spacing: 12) {
            HStack {
                if model.step != .capture {
                    Button("Back") { back() }
                        .buttonStyle(.glass)
                        .controlSize(.large)
                }
                Spacer()
                Button(model.step == .whatToDo ? "Save report" : "Next") {
                    next()
                }
                .buttonStyle(.glassProminent)
                .tint(Theme.conservationGreen)
                .controlSize(.large)
                .disabled(!canAdvance)
            }
        }
        .padding(.horizontal)
        .padding(.bottom, 8)
    }
```
The solid `.background(.bar)` is removed on purpose, so content scrolls under the glass.

- [ ] **Step 2: Run the suite**

Run: TEST_CMD
Expected: `** TEST SUCCEEDED **` (`ReportFlowViewModelTests` still pass, because navigation logic is unchanged).

- [ ] **Step 3: Commit**

```bash
git add Coastal/Features/Report/ReportView.swift
git commit -m "feat: floating Liquid Glass step controls in Report flow"
```

---

### Task 4: Glass prominent buttons and a minimizing tab bar

**Files:**
- Modify: `Coastal/Features/Auth/SignInView.swift:30`
- Modify: `Coastal/Features/Dashboard/DashboardView.swift:87`
- Modify: `Coastal/Features/Report/SaveConfirmationView.swift:19`
- Modify: `Coastal/Features/Shared/ProtocolDetailView.swift:61`
- Modify: `Coastal/App/RootView.swift` (after `.tint(Theme.oceanTeal)`)

**Interfaces:**
- Consumes: iOS 26 target (Task 1).
- Produces: nothing new.

- [ ] **Step 1: Swap the button styles**

In each of the four files, replace `.buttonStyle(.borderedProminent)` with `.buttonStyle(.glassProminent)`. Keep the `.tint(...)` line that follows each one exactly as is.

Verify:
```bash
cd /Users/raulriveromartinez/green-bird && grep -rn "borderedProminent" Coastal
```
Expected: no output.

- [ ] **Step 2: Minimize the tab bar on scroll**

In `RootView.swift`, change:
```swift
        .tint(Theme.oceanTeal)
```
to:
```swift
        .tint(Theme.oceanTeal)
        .tabBarMinimizeBehavior(.onScrollDown)
```

- [ ] **Step 3: Run the suite**

Run: TEST_CMD
Expected: `** TEST SUCCEEDED **`.

- [ ] **Step 4: Commit**

```bash
git add Coastal/Features/Auth/SignInView.swift Coastal/Features/Dashboard/DashboardView.swift \
  Coastal/Features/Report/SaveConfirmationView.swift Coastal/Features/Shared/ProtocolDetailView.swift Coastal/App/RootView.swift
git commit -m "feat: glass prominent buttons and minimizing tab bar"
```

---

### Task 5: Visual verification on iOS 27 and memory update

**Files:**
- Screenshots: `$CLAUDE_JOB_DIR/tmp/glass/*.png` (not committed)
- Modify: `~/.claude/projects/-Users-raulriveromartinez-green-bird/memory/liquid-glass-dock-deferred.md` and `MEMORY.md`

- [ ] **Step 1: Build, install, and launch on the iPhone 18 Pro (iOS 27) simulator**

```bash
cd /Users/raulriveromartinez/green-bird
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
xcodebuild -project Coastal.xcodeproj -scheme Coastal -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.0' -derivedDataPath build/glass build 2>&1 | tail -3
xcrun simctl boot "iPhone 18 Pro" || true
xcrun simctl install "iPhone 18 Pro" build/glass/Build/Products/Debug-iphonesimulator/Coastal.app
xcrun simctl launch "iPhone 18 Pro" com.greenbird.Coastal
open -b com.apple.dt.Devices
```
Expected: `** BUILD SUCCEEDED **`, then a launch PID.
Note: `build/` must be gitignored. Check with `git check-ignore build/glass`. If it isn't ignored, use `$CLAUDE_JOB_DIR/tmp/dd` as the derived data path instead.

- [ ] **Step 2: Capture screenshots for review (light, dark, Review Focus)**

For each screen — sign-in (if signed out), Home, Guide with a category selected, Report Capture/Identify (nothing selected → disabled Next)/Assess/What-to-do, Assistant, Log — navigate there in the simulator and run:
```bash
mkdir -p "$CLAUDE_JOB_DIR/tmp/glass"
xcrun simctl io "iPhone 18 Pro" screenshot "$CLAUDE_JOB_DIR/tmp/glass/<screen>-light.png"
```
Then `xcrun simctl ui "iPhone 18 Pro" appearance dark` and repeat with `-dark`. Then return to light mode.
For Review Focus 3: `xcrun simctl ui "iPhone 18 Pro" increase_contrast enabled`, screenshot Guide and Report, then disable it.
For Review Focus 4 and 5: scroll the Identify list to the bottom and screenshot.
Read every screenshot and check it against Review Focus 1–5. Show the user the set and wait for their approval. Do not mark the plan complete without it.

- [ ] **Step 3: Update memory**

Rewrite `liquid-glass-dock-deferred.md` to record that Liquid Glass was adopted on 2026-10-02 (iOS 26 target, controls layer only, cards and badges stay solid; spec path). Update its `MEMORY.md` line to match. Also update `green-bird-no-xcode-installed.md`: Xcode is now 27 with the iOS 27 runtime; `xcode-select` still points at CLT, so use `DEVELOPER_DIR`; the Simulator app is now DeviceHub (`com.apple.dt.Devices`).

- [ ] **Step 4: Final suite run**

Run: TEST_CMD
Expected: `** TEST SUCCEEDED **`.
