# Coastal — Plan 4: Supabase Backend Design

**Date:** 2026-06-19
**Status:** Approved (design) — pending spec review
**Predecessors:** Plan 1 (CoastalCore), Plan 2 (app shell), Plan 3 (screens, merged `5af61f6`)

## Goal

Replace the in-app stub providers with a real **Supabase** backend, behind the
existing `CoastalCore` protocol seams, so volunteers sign in with real accounts,
see their real assigned tasks, report sightings that persist to Postgres +
Storage, and receive expert-authored encyclopedia content over the air — while
the field flow keeps working **offline-first** (everything already routes through
`SyncQueue`/`SyncCoordinator` and SwiftData caches from Plan 3).

This plan adds **no new screens' worth of feature behavior** beyond a sign-in
screen + session gating; the six Plan-3 screens consume the new providers
unchanged because they already read everything through `@Environment` provider
keys.

## Non-goals (YAGNI)

- In-app sign-up / self-serve registration (accounts are org-provisioned).
- An admin/coordinator console (task assignment + content editing happen outside
  this app, directly in Supabase or a separate tool).
- Realtime subscriptions / push notifications.
- On-device Core ML species classification (still a later phase; the
  `SpeciesClassifier` seam stays the Noop stub).
- Multi-org tenancy modeling beyond `organization_name` on the profile.

## Key decisions (from brainstorming)

| Decision | Choice |
|---|---|
| Backend | **Supabase** (Postgres + Auth + Storage), live project supplied by user |
| Client | **Official `supabase-swift` SDK** (auth refresh, PostgREST, Storage) |
| Module boundary | **New SPM package `CoastalSupabase`** depending on `CoastalCore` + `supabase-swift`; `CoastalCore` stays Foundation-only |
| Content | **Server-side** `species` + `response_protocols`, seeded from current JSON; fetched + cached at launch; **bundled JSON is the offline seed/fallback** |
| Accounts | **Org-provisioned**, email/password **sign-in only**; sign-in screen + root session gating + sign-out in Settings |
| Content writes | **Admin-only** via RLS; volunteers read-only (safety-critical protocols stay controlled) |
| Secrets | Project URL + anon key in an untracked **`Secrets.xcconfig`** (gitignored), surfaced via Info.plist |

## Architecture

```
CoastalCore (Foundation-only)        ← protocols + value types, unchanged except +ContentProvider
  AuthProvider, ProfileProvider, SightingUploader, ContentProvider (new)
        ▲ implemented by
CoastalSupabase (new SPM package)     ← depends on CoastalCore + supabase-swift
  SupabaseClientFactory               ← builds SupabaseClient from URL + anon key
  SupabaseAuthProvider                ← GoTrue email/password + session
  SupabaseProfileProvider             ← PostgREST: profiles, volunteer_tasks
  SupabaseSightingUploader            ← Storage upload + PostgREST insert
  SupabaseContentProvider             ← PostgREST: species, response_protocols, content_version
  Row DTOs (internal)                 ← snake_case Codable structs ⇄ CoastalCore value types
        ▲ injected by
Coastal (app)                         ← inject real providers at CoastalApp; sign-in UI; secrets
```

**Mapping layer (important):** CoastalCore value types use camelCase JSON keys
and know nothing about the DB. Supabase columns are snake_case. So
`CoastalSupabase` defines **internal Row DTO** `Codable` structs with
`CodingKeys` mapping snake_case columns, and converts Row ⇄ CoastalCore value
type explicitly. CoastalCore models are never decoded directly from PostgREST.

## New seam: `ContentProvider` (added to CoastalCore)

```swift
public protocol ContentProvider: Sendable {
    /// Monotonic content version on the server. Cheap to call.
    func currentVersion() async throws -> Int
    /// Full species + protocols payload as a ContentBundle.
    func fetchContent() async throws -> ContentBundle
}
```

- A `BundledContentProvider` stub (CoastalCore) returns `ContentBundle.loadBundled()`
  at version `0` — preserves current behavior and offline default.
- App-layer `ContentStore` (new, app target): on launch, compares the server
  `currentVersion()` to a locally cached version; if newer (or no cache), calls
  `fetchContent()` and caches the bundle to the app container; otherwise serves
  the cache. On any failure (offline / first launch before sync) it falls back to
  the **bundled JSON**. The resolved `ContentBundle` is injected via the existing
  `\.contentBundle` environment key — no Encyclopedia/Report/Assistant changes.

## Database schema (SQL migrations committed to the repo)

All tables in `public`. Enum-typed columns are stored as `text` matching the
CoastalCore enum raw values exactly (validated by `check` constraints).

**`profiles`** (1:1 with `auth.users`)
- `id uuid PK references auth.users(id) on delete cascade`
- `display_name text not null`, `email text not null`
- `organization_name text not null`
- `role text not null default 'volunteer' check (role in ('volunteer'))`
- `is_admin boolean not null default false`  ← RLS only; not surfaced to the client model
- `updated_at timestamptz not null default now()`

**`volunteer_tasks`**
- `id uuid PK default gen_random_uuid()`
- `title text not null`, `detail text not null`
- `due_date timestamptz not null`, `location_name text not null`
- `latitude double precision`, `longitude double precision`
- `kind text not null check (kind in ('nestSurvey','photoLog','general'))`
- `status text not null default 'pending' check (status in ('pending','done'))`
- `assigned_to_user_id uuid not null references auth.users(id) on delete cascade`

**`sightings`**
- `id uuid PK`  ← client-generated (matches `Sighting.id`) for idempotent upload
- `reporter_user_id uuid not null references auth.users(id) on delete cascade`
- `species_id text`  (nullable; FK to `species(id)` *not* enforced to tolerate unknown picks)
- `condition text not null check (condition in ('healthy','injured','stranded','nesting','bleached','dead','entangled','unknown'))`
- `notes text not null default ''`
- `latitude double precision`, `longitude double precision`
- `timestamp timestamptz not null`
- `photo_paths text[] not null default '{}'`  ← Storage object paths
- `shown_protocol_id text`
- `created_at timestamptz not null default now()`

**`species`**
- `id text PK`, `common_name text not null`, `scientific_name text not null`
- `category text not null check (category in ('turtle','manatee','coral','fish','invasive','bird','plant','jellyfish','ray','other'))`
- `protected_status text not null check (protected_status in ('protected','endangered','invasive','common'))`
- `traits text[] not null default '{}'`, `reference_photo_names text[] not null default '{}'`
- `protocol_ids text[] not null default '{}'`

**`response_protocols`**
- `id text PK`, `species_id text not null references species(id)`
- `condition text not null check (... same as sightings ...)`
- `urgency text not null check (urgency in ('info','caution','urgent'))`
- `dos text[] not null default '{}'`, `donts text[] not null default '{}'`
- `contact_name text not null`, `contact_phone text not null`

**`content_version`** (single row, `id int PK default 1`)
- `version int not null default 1`, `updated_at timestamptz not null default now()`
- A trigger on `species`/`response_protocols` writes bumps `version`.

**Storage:** bucket `sighting-photos` (private). Object path convention:
`{reporter_user_id}/{sighting_id}/{local_filename}`.

### Row Level Security

RLS enabled on all tables.

- `profiles`: a user can `select`/`update` **their own** row (`id = auth.uid()`).
- `volunteer_tasks`: a user can `select` rows where `assigned_to_user_id = auth.uid()`.
  Insert/update/delete: admins only.
- `sightings`: a user can `insert` rows where `reporter_user_id = auth.uid()` and
  `select` their own rows. No update/delete from the client.
- `species`, `response_protocols`, `content_version`: `select` to **any
  authenticated user**; `insert/update/delete` only where the caller's
  `profiles.is_admin` is true.
- Storage `sighting-photos`: a user may `insert`/`select` objects under a path
  whose first segment equals their `auth.uid()`.

### Seeding

A migration seeds `species` + `response_protocols` from the current bundled JSON
(the same content `ContentBundle.loadBundled()` ships), and inserts the
`content_version` row at `version = 1`. This keeps server content identical to
the offline fallback at launch.

## Provider behavior

**`SupabaseAuthProvider`**
- `signIn(email:password:)` → GoTrue sign-in; returns `AuthSession(userID, token)`.
- `currentSession()` → the SDK's persisted session if present (works offline,
  no network); maps to `AuthSession`. Returns `nil` when signed out / never
  signed in.
- `signOut()` → GoTrue sign-out + clears persisted session.
- Session persistence uses the SDK's default secure storage (Keychain-backed).

**`SupabaseProfileProvider`**
- `profile(for:)` → `select` from `profiles` where `id = userID` → `UserProfile`.
- `assignedTasks(for:)` → `select` from `volunteer_tasks` where
  `assigned_to_user_id = userID` order by `due_date` → `[VolunteerTask]`.

**`SupabaseSightingUploader`** (`upload(_:Sighting)`)
1. For each local `photoFilenames` entry, load bytes from `PhotoStore` and
   upload to `sighting-photos/{userID}/{sightingID}/{filename}` (skip if the
   object already exists — idempotent).
2. `upsert` the `sightings` row keyed on `id` (idempotent re-sync), with
   `photo_paths` set to the uploaded object paths.
- Idempotency matters because `SyncQueue.flush()` may retry; re-running upload for
  an already-synced sighting must not duplicate rows or error.
- Photo bytes come from the app's `PhotoStore`; the uploader is constructed with
  a reference to it (app wires this at injection).

**`SupabaseContentProvider`**
- `currentVersion()` → `select version from content_version limit 1`.
- `fetchContent()` → `select *` from `species` + `response_protocols`, map to a
  `ContentBundle`.

## App wiring (Coastal target)

- **Secrets:** `Coastal/Config/Secrets.xcconfig` (gitignored) defines
  `SUPABASE_URL` + `SUPABASE_ANON_KEY`; `project.yml` references it and exposes
  the values via Info.plist. A committed `Secrets.example.xcconfig` documents the
  keys. A small `SupabaseConfig` reads them at launch.
- **Injection:** `CoastalApp` builds one `SupabaseClient` and injects
  `SupabaseAuthProvider`, `SupabaseProfileProvider`, `SupabaseSightingUploader`,
  and the resolved `ContentBundle` (via `ContentStore`) into the environment,
  replacing the stubs. `LocalSightingUploader` stub is retired from the default
  path (kept for previews/tests).
- **Session gating:** a root `AppRootView` observes auth state. No session →
  `SignInView` (email/password, error display, loading state). Session present →
  the existing `RootView` tab app. `SignInView` calls `authProvider.signIn`,
  then transitions.
- **Sign-out:** Settings gains a "Sign out" action calling `authProvider.signOut()`,
  returning to `SignInView`. On sign-out, local SwiftData caches for the previous
  user are cleared.

## Offline-first guarantees (unchanged from Plan 3, now real)

- Sighting capture/save → SwiftData + `SyncQueue` enqueue (no network needed).
- `SyncCoordinator` flush uploads pending sightings when online; failures keep
  records `.pending`/`.failed` locally (no data loss). Manual "Sync now" + the
  app's existing pending-count UI drive it.
- Profile + tasks are cached in SwiftData (Plan 3); a provider failure falls back
  to the cache and flips the offline indicator.
- Content falls back to the bundled JSON when the server is unreachable.

## Testing strategy

- **CoastalCore:** `ContentProvider` protocol + `BundledContentProvider` stub +
  unit tests; existing 18 tests + 44 specs stay green.
- **CoastalSupabase (unit):** Row DTO ⇄ value-type mapping tests (round-trip,
  enum raw values, snake_case keys, null handling) — pure, no network. Where the
  SDK exposes a seam, request-shape tests via a mocked transport (URLProtocol).
- **Integration smoke (gated on secrets present):** against the live project —
  sign in with a test account, fetch profile + tasks, upload a sighting + photo,
  read it back, fetch content + version. Skipped automatically when
  `Secrets.xcconfig` is absent (so CI / a fresh clone still builds).
- **Manual end-to-end:** sign in → Home shows real assigned tasks → report a
  sighting (photo + coords) → row + photo visible in Supabase → Log badge flips
  Pending→Synced → content renders from server → sign out returns to sign-in.
- Build/test command stays the XcodeGen + `xcodebuild test` flow; the new package
  is a local SPM dependency.

## Likely decomposition (each its own reviewed task)

1. SQL migrations: tables, constraints, RLS policies, `content_version` trigger.
2. SQL seed: `species` + `response_protocols` from bundled JSON; `content_version`.
3. `ContentProvider` protocol + `BundledContentProvider` stub + tests (CoastalCore).
4. `CoastalSupabase` package scaffold: add `supabase-swift`, `SupabaseClientFactory`, Row DTOs + mapping tests.
5. `SupabaseAuthProvider` + tests.
6. `SupabaseProfileProvider` + tests.
7. `SupabaseSightingUploader` (Storage + idempotent upsert) + tests.
8. `SupabaseContentProvider` + app `ContentStore` (cache + bundled fallback) + tests.
9. App: secrets config + provider injection at `CoastalApp`.
10. App: `SignInView` + root session gating + Settings sign-out + cache clear.
11. Full verification: unit + gated integration smoke + manual end-to-end run.

## Open risks / notes

- The anon key is public-by-design (RLS enforces access); kept out of git as good
  practice, not because exposure breaks security.
- A test volunteer account + at least one assigned task + admin seed access are
  needed in the live project for the integration/manual steps. The user provides
  credentials and runs the SQL migrations (or grants a way to).
- Idempotent sighting upsert (keyed on client UUID) is the safeguard against
  `SyncQueue` retries duplicating data.
- `is_admin` is RLS-only and intentionally not added to the `UserProfile` model
  (volunteers never need it).
