# Coastal iOS App — Design Spec

**Date:** 2026-06-13
**Status:** Approved (pending spec review)
**Builds on:** `docs/superpowers/specs/2026-06-12-coastal-field-assistant-design.md`
**Plan position:** Phase 1, Plan 2 (the iOS app). Consumes the completed
`CoastalCore` package (Plan 1); precedes the Supabase backend (Plan 3).

## Summary

The native iOS client (`Coastal`) for South Florida marine-conservation
volunteers. This spec expands the original field-tool vision into a richer,
section-based app: a **dashboard of assigned tasks**, a browsable
**encyclopedia** of significant South Florida marine life, an **identification
assistant**, the original **report flow** (capture → identify → assess → expert
protocol → log), and a **sightings history** — all offline-first, with the beach
theme (sand + ocean-teal + conservation-green).

This is a **UI-first iteration (Approach A):** all sections are built as real,
navigable SwiftUI screens, populated by **sample data through provider seams**,
with the offline *domain* logic already real via `CoastalCore`. The Supabase
backend (users, profiles, tasks, sightings, storage, auth) is **not built this
round** — it slots in behind the same provider protocols in Plan 3 with no UI
rework.

## What changed from the original spec

The original Plan 2 described a focused capture→protocol→log tool with optional
anonymous identity. This iteration deliberately grows it:

- **Per-user accounts are now required** (each volunteer has a backend profile).
  Sign-in happens when online; session + assigned tasks are cached locally so
  the field flow still works fully offline.
- **A task/assignment concept** is added: a "higher entity" (the non-profit's
  staff) assigns tasks to volunteers. **Assignment happens outside this app**
  (Supabase dashboard now, dedicated admin tool later) — the iOS app is the
  **volunteer client only** and merely *consumes* assigned tasks.
- **The backend grows** from just *sightings* to *users + profiles + tasks +
  sightings + storage + auth*. (Captured in Plan 3, not here.)

## Goals

- Deliver a **runnable, navigable iOS app** that demonstrates the full product
  vision and look-and-feel.
- Keep **100% of the field flow working offline** (bundled content + local cache).
- Establish **clean backend seams** (`AuthProvider`, `ProfileProvider`, reuse of
  `SightingUploader`) so Plan 3 plugs in without UI changes.
- Preserve the safety-critical rule: **guidance is expert-authored, never
  AI-generated.**

## Non-Goals (this iteration)

- **No real backend.** Auth, profile, and tasks are served by stub providers
  returning sample data. No network calls.
- **No task assignment / admin UI** — volunteer client only.
- **Functional chatbot.** The Assistant is a **visual-only** mockup this round
  (static/scripted), to establish placement and framing.
- **No Core ML model.** The identify step exposes a `SpeciesClassifier` seam with
  a no-op stub; the trained model is Phase 2.
- Coverage beyond South Florida; Android.

## Architecture

New Xcode project `Coastal` (SwiftUI app lifecycle), **deployment target iOS 17**
(SwiftData requires it; SDK present is iOS 18.2). Depends on the local
`CoastalCore` Swift package for all domain logic — the app adds presentation,
device, and backend-seam layers only.

**Layers:**

1. **Navigation shell** — a `TabView` dock with five tabs: Home (Dashboard),
   Guide (Encyclopedia), Report (center "+"), Assistant, Log (My Sightings).
   Settings is a toolbar item, not a dock slot. The root composes and injects
   providers via the SwiftUI environment.
2. **Feature modules** — one folder each, a SwiftUI view + an `@Observable` view
   model: `Dashboard`, `Encyclopedia`, `Report` (multi-step flow), `Assistant`,
   `Sightings`, `Settings`.
3. **Provider seams (protocols)** — the backend boundary:
   - `AuthProvider` — session / sign-in state.
   - `ProfileProvider` — volunteer profile + assigned tasks.
   - Reuses `CoastalCore.ContentBundle` (bundled species/protocols) and
     `CoastalCore.SightingUploader`.
   - **This round:** stub implementations returning sample data. **Plan 3:**
     Supabase implementations of the same protocols.
   - The new protocol definitions (`AuthProvider`, `ProfileProvider`) live in
     `CoastalCore` alongside `SightingUploader`, keeping the domain boundary in
     one place; implementations live in the app.
4. **Local persistence (SwiftData)** — saved `Sighting` reports plus *cached*
   profile & tasks so the dashboard works offline. Photos are written to the app
   container; filenames are stored on the sighting (matching
   `Sighting.photoFilenames`). Each cached/persisted `CoastalCore` value type
   (`Sighting`, `VolunteerTask`, `UserProfile`) gets a thin SwiftData `@Model`
   wrapper with explicit map-to / map-from-value-type conversions, keeping the
   `CoastalCore` structs canonical and platform-free.
5. **Device services** — `PhotosPicker`/camera for capture; `CoreLocation` for
   GPS with a **manual approximate-location fallback** in the Report flow.
6. **Core ML slot** — a `SpeciesClassifier` protocol in the identify step;
   no-op stub now, trained model drops in for Phase 2.

**Offline behavior:** every screen reads local data (bundled content + SwiftData
cache). Network touches happen *only* through providers, so airplane-mode is the
default-working case; the report sync queue (`CoastalCore.SyncQueue`) flushes via
the stub uploader and, later, Supabase.

## New Data Models

Added to `CoastalCore` as `Codable`/`Sendable` value types (consumed by the new
providers; persisted/cached in the app):

### UserProfile
- `id`, `displayName`, `email`
- `organizationName` (the non-profit the volunteer reports to)
- `role` (volunteer — single role this iteration)

### VolunteerTask
- `id`, `title`, `detail`
- `dueDate`
- `locationName` + optional `latitude`/`longitude`
- `kind` (e.g. nest-survey / photo-log / general)
- `status` (pending / done)
- `assignedToUserID`

(`Species`, `ResponseProtocol`, `Sighting`, and the enums already exist in
`CoastalCore` from Plan 1 and are unchanged.)

## Sections & Screens

1. **Dashboard** — greeting, **today's tasks** (from `ProfileProvider`,
   cached locally), a pending-sync summary, and a prominent "Report a sighting"
   button.
2. **Report flow** (4 steps): **Capture** (photo(s), "why are you reporting"
   reason, GPS or manual location, comments) → **Identify** (category filter +
   species list, with an "Ask the Assistant" hand-off; `SpeciesClassifier` seam)
   → **Assess** (condition for the chosen species) → **What to do** (the core
   moment: `ProtocolSelector` resolves the expert `ResponseProtocol` — urgency
   banner, do's/don'ts, tap-to-call contact) → **Save** (writes `Sighting` to
   SwiftData, enqueues in `SyncQueue`).
3. **Encyclopedia** — browse significant South Florida marine life by category
   (Coral featured prominently), each entry showing reference photos, key traits,
   and a link to its expert protocol.
4. **Assistant** — identification helper that points to encyclopedia entries and
   **hands off to expert protocols; never invents care advice.** Visual-only this
   iteration.
5. **My Sightings** — local report history with pending/synced badges.
6. **Settings / Profile** — reporter info, offline-data status, content version.
   Accessed from a header icon.

## Design System

A small shared theme: **sand** surfaces (`#f4ecd8`), **ocean-teal** primary
(`#1b7a8c`), **conservation-green** action accent (`#3fa34d`), with urgency
colors (urgent red / caution gold / info teal) driven by `UrgencyLevel`. Defined
once as SwiftUI `Color` assets + typography, applied across all sections.

## Testing

- **CoastalCore additions** (`UserProfile`, `VolunteerTask`, new provider
  protocols) covered by the existing spec-executable harness
  (`swift run CoastalCoreSpecs`); migrates to XCTest now that Xcode is installed.
- **Stub providers** return deterministic sample data, making view models
  testable without a backend.
- **Offline behavior** verified by the fact that no screen path requires the
  network (providers are local stubs this round).
- Manual run in the iOS Simulator once an iOS 18.2 runtime + device are created
  (none exist yet — see Dependencies).

## Dependencies / Open Questions

- **Simulator runtime:** no simulator devices/runtimes are created yet. Building
  against the simulator SDK works; *running* the app needs an iOS 18.2 runtime
  downloaded and a device created first.
- **Sample content:** the dashboard tasks, profile, and assistant responses use
  hand-authored sample data this round; real data arrives with Plan 3.
- **Plan 3 (backend) scope grew:** it must now provision users/profiles/tasks in
  addition to sightings + storage. Tracked for the next plan, not here.
- **Expert protocol content** for the full South Florida species set remains to
  be authored/vetted by the non-profit (unchanged from the original spec).
