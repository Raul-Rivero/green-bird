# Progress Report — Coastal Field Assistant (`green-bird`)

**Date:** 2026-06-12
**Branch:** `coastalcore-package`
**Status:** Phase 1, Plan 1 (`CoastalCore` package) complete and verified.

---

## 1. Project overview

`green-bird` is an **offline-first iOS app** for volunteers of a **South Florida**
marine/coastal conservation non-profit. In the field, a volunteer who is unsure
what to do captures a photo (or types a description) of coastal life — animal,
plant, or reef — and the app:

1. **Identifies the species**,
2. **Assesses its condition / threat**,
3. shows **expert-authored response protocols** ("what to do"), and
4. **logs the sighting**, syncing to the non-profit when signal returns.

It must work **fully offline** in the field.

## 2. Key decisions (locked in)

| Decision | Choice | Notes |
|----------|--------|-------|
| Platform | **Native iOS, SwiftUI** | Core ML for on-device ID later |
| Connectivity | **Fully offline** field flow | Network only for sync + content updates |
| Scope | **South Florida** species | Curated, bounded list |
| Guidance source | **Expert-authored protocols** | Never AI-generated (safety-critical) |
| Backend | **Supabase** | Postgres + Storage + Auth |
| AI photo-ID | **Phased to later** | Core ML model must still be created (no dataset yet) |

Design spec: `docs/superpowers/specs/2026-06-12-coastal-field-assistant-design.md`
Plan 1 detail: `docs/superpowers/plans/2026-06-12-coastalcore-package.md`

## 3. Phase 1 decomposition

| Plan | Scope | Status |
|------|-------|--------|
| **1. `CoastalCore` package** | Models, bundled content + validation, protocol-selection, offline sync-queue | ✅ **Done** |
| 2. iOS app (`Coastal`) | SwiftUI screens, camera, GPS, SwiftData, Supabase client, Core ML slot | ⏳ Not started — **needs Xcode** |
| 3. Supabase backend | Postgres schema, Storage bucket, RLS, sync | ⏳ Not started — doable now |

## 4. What was built (Plan 1: `CoastalCore`)

A platform-agnostic Swift Package — **no SwiftUI/SwiftData/CoreLocation/Supabase
imports** — so it builds under Command Line Tools and is consumed later by both the
iOS app and the Phase-2 Core ML classifier.

```
CoastalCore/
  Package.swift
  Sources/CoastalCore/
    Models/{Enums,Species,ResponseProtocol,Sighting}.swift
    Content/{ContentBundle,ContentValidator}.swift
    Logic/ProtocolSelector.swift
    Sync/{SightingUploader,SyncQueue}.swift
    Resources/{species,protocols}.json
  Sources/CoastalCoreSpecs/{Harness,Specs,main}.swift
```

- **Models** — `Species`, `ResponseProtocol`, `Sighting`, plus enums
  (`SpeciesCategory`, `ProtectedStatus`, `Condition`, `UrgencyLevel`, `SyncStatus`),
  all `Codable` / `Sendable`.
- **Content** — bundled South Florida seed data (loggerhead turtle, West Indian
  manatee, staghorn coral, red lionfish) with real FWC Wildlife Alert contact
  (888-404-3922); `ContentBundle` loader via `Bundle.module`; `ContentValidator`
  guaranteeing every species has ≥1 protocol and every protocol resolves with a
  valid contact (no field dead-ends).
- **Logic** — `ProtocolSelector`: species + condition → exact match, falling back
  to the species' `unknown`-condition protocol.
- **Sync** — `actor`-based offline `SyncQueue` with an injectable
  `SightingUploader`: enqueue offline, flush when online, failed uploads stay
  queued and retry. The real Supabase uploader plugs in later.
- **Integration spec** — full offline flow: load → validate → identify → assess →
  select protocol → enqueue → sync.

## 5. Verification

```
cd CoastalCore && swift run CoastalCoreSpecs
→ ✅ All specs passed (44 checks)
```

**Environment adaptation:** this Mac has only **Command Line Tools**, not full
Xcode — so `XCTest` and the iOS Simulator are unavailable. Test *logic* is
identical but runs as a spec executable (`swift run CoastalCoreSpecs`, assertion
harness, non-zero exit on failure) instead of `swift test`. It moves to XCTest
verbatim once Xcode is installed.

## 6. Git state

Branch `coastalcore-package`, clean working tree. Commits:

```
docs: add CoastalCore implementation plan; ignore .build
test: add CoastalCore spec suite incl. offline integration flow
feat: add ProtocolSelector and offline SyncQueue
feat: add bundled South Florida content, loader, and validator
feat: add CoastalCore domain enums and models
chore: scaffold CoastalCore package with spec harness
Add coastal field assistant design spec   (on default branch)
```

## 7. What's next

1. **Plan 3 — Supabase backend** (no Xcode needed): create project, `sightings`
   table + photo Storage bucket + RLS, and the upload contract the
   `SightingUploader` implements. Supabase tools already authenticated.
2. **Plan 2 — iOS app**: author SwiftUI screens, SwiftData persistence, camera/GPS,
   Supabase uploader, and the Core ML slot. Source can be authored now; **building
   /running requires installing Xcode** from the App Store.

---

## Appendix A — Literal handoff message (verbatim, as requested)

> Done. Here's where things stand.
>
> ## Plan 1 complete: CoastalCore package ✅
>
> The entire offline domain layer is built, tested, and committed. Verified with:
>
> cd CoastalCore && swift run CoastalCoreSpecs   →   ✅ All specs passed (44 checks)
>
> What's in it:
> - Models — Species, ResponseProtocol, Sighting, and the supporting enums (Condition, UrgencyLevel, ProtectedStatus, etc.), all Codable/Sendable.
> - Content — bundled South Florida seed data (species.json / protocols.json: loggerhead turtle, manatee, staghorn coral, lionfish, with real FWC Wildlife Alert contact), a ContentBundle loader via Bundle.module, and a ContentValidator that guarantees no volunteer hits a dead end (every species has a protocol, every protocol resolves and has a contact).
> - Logic — ProtocolSelector: species + condition → exact match, falling back to the species' unknown protocol.
> - Sync — an actor-based offline SyncQueue with an injectable SightingUploader: enqueue offline, flush when online, failed uploads stay queued and retry. The real Supabase uploader plugs in later.
> - An end-to-end integration spec proving the full offline flow: load → validate → identify → assess → select protocol → enqueue → sync.
>
> One adaptation worth flagging: this Mac has only Command Line Tools, not full Xcode — so XCTest and the iOS Simulator aren't available. I kept the test logic identical but run it as a spec executable (swift run CoastalCoreSpecs) instead of swift test. It moves to XCTest verbatim once Xcode is installed. (I saved this to memory so it's not a surprise next session.)
>
> All work is on the coastalcore-branch with clean, per-area commits.
>
> What's next
>
> Two remaining Phase 1 pieces:
>
> 1. Plan 3 — Supabase backend (doable right here, now): create the project, sightings table + photo Storage bucket + RLS, and the upload contract the SightingUploader will implement. You've already authenticated the Supabase tools.
> 2. Plan 2 — iOS app (SwiftUI screens, SwiftData, camera/GPS, Supabase uploader, Core ML slot): I can author all the source now, but building/running it needs you to install Xcode from the App Store.
>
> Want me to go straight into the Supabase backend next (no Xcode needed), or start authoring the iOS app source so it's ready for when you install Xcode?
