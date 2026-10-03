# Coastal — Liquid Glass Adoption Design

**Date:** 2026-10-02
**Status:** Approved in conversation, pending spec review
**Supersedes:** the "Liquid Glass deferred" decision of 2026-06-13

## Goal

Make Coastal look like a current iPhone app by adopting Apple's Liquid Glass design language. Use real Liquid Glass (iOS 26+ APIs), not a material approximation.

**Success looks like:** on an iOS 26+ device, the tab bar, navigation bars, and the app's floating controls are Liquid Glass. Field content stays easy to read outdoors.

## Decisions

| Decision | Choice | Why |
|---|---|---|
| Deployment target | iOS 26.0 (was 17.0) | Pre-1.0, no shipped users. Avoids `#available` fallback paths and testing two looks. Drops iPhone XS/XR and older. |
| Scope of glass | Controls layer only (approach A) | Matches Apple's guidance. Glass on content cards hurts readability in sunlight. |
| Tab bar | Minimizes on scroll down | Standard behavior in current iPhone apps. One line, easy to drop. |
| Palette | Unchanged | Existing `Theme` colors become glass tints. The sand background shows through the glass. |

## Toolchain

- Xcode 27 / iOS 27 SDK (installed). System chrome adopts Liquid Glass automatically when built against this SDK.
- Install the iOS 27 simulator runtime. The only runtime installed now is iOS 18.3, which shows the old look.
- `project.yml`: set `options.deploymentTarget.iOS` to `"26.0"`, then regenerate with `xcodegen`.
- `CoastalCore` (iOS 16) and `CoastalSupabase` (iOS 17) package minimums stay as they are. A package minimum lower than the app's target is valid, and both packages are UI-free.

## Code changes

### Automatic (no code)
The `TabView` dock, navigation bars, toolbars, and sheets become Liquid Glass once the app is built and run on iOS 26+.

### `App/RootView.swift`
- Add `.tabBarMinimizeBehavior(.onScrollDown)` to the `TabView`.

### `Features/Report/ReportView.swift` — step navigation bar
- Remove the solid `.background(.bar)` strip.
- Put Back and Next/Save in a `GlassEffectContainer` as floating buttons:
  - Back: `.buttonStyle(.glass)`
  - Next / Save report: `.buttonStyle(.glassProminent)`, `.tint(Theme.conservationGreen)`, keeping the `.disabled(!canAdvance)` behavior.
- Keep it in `.safeAreaInset(edge: .bottom)` with horizontal padding, so content scrolls underneath the glass.

### New `Features/Shared/GlassChip.swift`
- One chip view replaces the duplicated `chip(title:isSelected:action:)` functions in `EncyclopediaView` and `IdentifyStepView`.
- Unselected: `.glassEffect(.regular.interactive(), in: .capsule)`, primary text.
- Selected: `.glassEffect(.regular.tint(Theme.oceanTeal).interactive(), in: .capsule)`, white text.
- The row of chips is wrapped in a `GlassEffectContainer` so neighboring chips blend correctly.
- Keep the selection as a button, with the same accessibility label as today (the chip title).

### Prominent buttons → `.glassProminent`
Swap `.borderedProminent` for `.glassProminent` and keep each existing tint:
- `Features/Auth/SignInView.swift`
- `Features/Dashboard/DashboardView.swift`
- `Features/Report/SaveConfirmationView.swift`
- `Features/Shared/ProtocolDetailView.swift`
- (`ReportView` is covered above.)

### Explicitly unchanged
- `Card` — stays a solid rounded card. It holds content.
- `UrgencyBadge` — stays solid red/amber/teal. The color carries meaning.
- `AssessStepView` condition rows — content selections, so they stay solid.
- `Theme` colors and fonts.

## Verification

1. `xcodebuild test` on the iOS 27 simulator. The existing `CoastalTests` suite must pass (it covers view models, not visuals).
2. Build and run on an iOS 27 iPhone simulator. Screenshot Home, Guide (with a chip selected), each of the 4 Report steps, Assistant, Log, and Sign-in, in light and dark mode.
3. The user reviews the screenshots before commit.
4. Update the `liquid-glass-dock-deferred` memory: the decision is now done, not deferred.

## Out of scope

- Redesigning layouts, colors, or typography.
- Custom glass morphing transitions between screens (`glassEffectID`).
- iPad layouts (the app is iPhone-only: `TARGETED_DEVICE_FAMILY: "1"`).
