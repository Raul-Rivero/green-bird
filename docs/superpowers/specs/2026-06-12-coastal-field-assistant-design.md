# Coastal Field Assistant — Design Spec

**Date:** 2026-06-12
**Status:** Approved (pending spec review)
**Region:** South Florida

## Summary

A native iOS app for volunteers of a marine/coastal conservation non-profit.
When a volunteer in the field is unsure what to do, they capture a photo (or
type a description) of coastal life — an animal, plant, or reef organism — and
the app helps them **identify the species**, **assess its condition/threat**,
shows **expert-authored response protocols** ("what to do"), and **logs the
sighting**. The app must work **fully offline** in the field, syncing reports to
the non-profit's backend when connectivity returns.

## Goals

- Give volunteers trustworthy, in-the-moment guidance for coastal life
  encounters in South Florida.
- Work with **zero connectivity** for the entire field flow (remote beaches,
  boats, tidal zones).
- Capture structured sighting data for the non-profit's records / citizen
  science.
- Keep safety-critical guidance **expert-authored**, never AI-improvised.

## Non-Goals (MVP)

- Automatic photo-based species identification (deferred to Phase 2 — see
  Phasing). MVP uses field-guide-assisted manual identification.
- Coverage beyond South Florida species.
- Android (iOS-first; native Core ML chosen for best on-device vision later).

## Key Decisions

- **Platform:** Native iOS, SwiftUI. Core ML for on-device identification in
  Phase 2.
- **Offline:** Fully offline-first. Network used only to sync reports up and
  pull content updates down.
- **Scope:** One region — South Florida — a curated, bounded species set.
- **Guidance:** Expert-authored protocols (vetted, deterministic, offline). No
  on-the-fly LLM guidance for safety-critical advice.
- **Backend:** Supabase (Postgres + Storage + Auth). Generous free tier suited
  to a non-profit. (Cloudflare is an acceptable alternative if preferred.)
- **AI phasing:** Phase 1 ships the full offline app without the classifier;
  Phase 2 trains and drops in a Core ML model. The model needs to be created
  (no labeled dataset exists yet).

## Architecture

Native iOS app (SwiftUI), offline-first:

- **App layer (SwiftUI):** screens for capture, identify-assist, condition
  assessment, protocols, and "my sightings."
- **Local store (SwiftData or Core Data + SQLite):** bundled South Florida
  species guide, expert protocols, and the volunteer's captured sightings +
  photos.
- **Sync service:** background queue that pushes sightings to the backend when
  signal returns and pulls updated species/protocol content (versioned).
- **Backend (Supabase):** Postgres for sightings, Storage for photos, Auth for
  lightweight volunteer accounts.
- **Core ML slot (Phase 2):** a defined interface in the identify-assist screen
  where the trained classifier drops in later. Phase 1 leaves this as assisted
  manual ID, so nothing blocks on the model.

## Data Model

### Species (bundled, read-only)
- Common + scientific name
- Category (turtle / manatee / coral / fish / invasive / bird / plant / …)
- `protectedStatus` (protected / endangered / invasive / common)
- Reference photos
- Key visual traits (for filtering in the field guide)
- Links to its protocols

### Protocol (bundled, expert-authored)
- Tied to a **species** and a **situation** (e.g. injured / stranded / nesting /
  bleached / invasive-sighting / dead / healthy)
- Do / don't steps
- Urgency level
- Contact info (e.g. FWC Wildlife Alert 888-404-3922)
- This is the safety-critical, expert-vetted content.

### Sighting (created by volunteer)
- Photo(s)
- Free-text notes
- GPS location + timestamp (auto-attached)
- Chosen / assessed species
- Condition
- Which protocol was shown
- `syncStatus` (pending / synced)

## Volunteer Flow (Screens)

1. **Home** — prominent "Identify / Report" action, plus "My Sightings" and
   "Browse Field Guide." Works with zero signal.
2. **Capture** — take/import photo(s) and/or type a description. GPS + timestamp
   auto-attached.
3. **Identify-assist (Phase 1)** — narrow down via the field guide: filter by
   category and visual traits, compare reference photos, pick the match.
   *(Phase 2: Core ML model pre-selects top candidates on this same screen.)*
4. **Assess condition** — structured prompts (injured / stranded / nesting /
   bleached / dead / healthy) to select the correct protocol.
5. **Protocol / What to do** — expert steps for that species + condition:
   urgency banner, do's and don'ts, tap-to-call contact. The core moment.
6. **Save & sync** — saved locally immediately; "pending sync" badge; uploads
   automatically when signal returns.
7. **My Sightings** — local history, each marked pending/synced.

## Offline & Sync Behavior

- **100% of the field flow works offline** — capture, field guide, assessment,
  protocols, and saving all read/write the local store only.
- Photos and sighting records queue locally; background sync flushes them to
  Supabase when connectivity returns, with retry on failure.
- Content (species + protocols) is **bundled in the app**, so it works on first
  launch with no network, and refreshes from the backend when online
  (versioned — only pull changes).
- **Identity:** lightweight. An anonymous device ID works offline immediately;
  optional email sign-in lets the non-profit attribute and follow up on reports.
  Auth never blocks field use.

## Phasing

- **Phase 1 (this build):** the entire offline app — capture, field-guide-
  assisted ID, condition assessment, expert protocols, local logging, and sync.
  Fully useful in the field on day one.
- **Phase 2 (later):** train a Core ML classifier on South Florida species
  (Create ML on iNaturalist / GBIF / FWC imagery) and drop it into the
  identify-assist screen for automatic photo-ID. No rework — the slot is
  designed in from the start.

## Testing

- **Unit:** data model; protocol-selection logic (species + condition → correct
  protocol); sync queue (pending → synced, retry).
- **Offline simulation:** airplane-mode tests proving the full flow works and
  reports queue + flush correctly.
- **Content validation:** every species has ≥1 protocol; every protocol has
  valid contact info — so no volunteer hits a dead end.

## Open Questions / Dependencies

- **Expert protocol content** for South Florida species must be authored/vetted
  by the non-profit's marine experts (the app serves it; it does not invent it).
- **Initial species list** for South Florida to bundle (a few hundred species
  volunteers realistically encounter).
- **Phase 2 training data** sourcing (iNaturalist / GBIF / FWC) and Create ML
  pipeline — out of scope for Phase 1 but informs the identify-assist interface.
- Backend choice confirmed as Supabase (Cloudflare alternative noted).
