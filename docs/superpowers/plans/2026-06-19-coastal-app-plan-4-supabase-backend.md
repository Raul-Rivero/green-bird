# Coastal App — Plan 4: Supabase Backend Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the in-app stub providers with a real Supabase backend (Auth + Postgres + Storage) behind the existing `CoastalCore` protocol seams, add a sign-in screen with root session gating, and move encyclopedia content server-side with a bundled-JSON offline fallback.

**Architecture:** A new `CoastalSupabase` SPM package depends on `CoastalCore` + `supabase-swift` and holds concrete provider implementations (auth, profile, sighting upload, content). `CoastalCore` stays Foundation-only; one new protocol (`ContentProvider`) is added there. The app injects the Supabase providers at `CoastalApp` instead of stubs and gains a `SignInView` + session gating. Offline-first behavior (SwiftData caches + `SyncQueue`/`SyncCoordinator` from Plan 3) is unchanged; the uploader now talks to Supabase.

**Tech Stack:** Swift 5 language mode, SwiftUI, SwiftData, `supabase-swift` 2.x (PostgREST + GoTrue/Auth + Storage), XcodeGen, XCTest, Swift Package Manager, Supabase (Postgres + RLS + Storage), SQL migrations.

## Global Constraints

- **Swift 5 language mode**, iOS 17 deployment target (matches Plan 3).
- **`CoastalCore` stays Foundation-only** — no Supabase/SwiftUI/SwiftData imports. Concrete Supabase code lives ONLY in the new `CoastalSupabase` package. The only CoastalCore change in this plan is adding the `ContentProvider` protocol + a `BundledContentProvider` stub.
- **`supabase-swift` pinned to `from: "2.0.0"`** (2.x major). Use the 2.x async API: `SupabaseClient(supabaseURL:supabaseKey:)`, `client.auth.signIn(email:password:)`, `client.auth.session`, `client.auth.signOut()`, `client.from("t").select().eq("c", value: v).execute()`, `client.storage.from("bucket").upload(path:file:options:)`.
- **Enum columns are stored as `text` matching CoastalCore enum raw values verbatim:** `SpeciesCategory` (turtle, manatee, coral, fish, invasive, bird, plant, jellyfish, ray, other); `ProtectedStatus` (protected, endangered, invasive, common); `Condition` (healthy, injured, stranded, nesting, bleached, dead, entangled, unknown); `UrgencyLevel` (info, caution, urgent); `TaskKind` (nestSurvey, photoLog, general); `TaskStatus` (pending, done); `VolunteerRole` (volunteer); `SyncStatus` (pending, syncing, synced, failed).
- **Row DTO mapping layer:** PostgREST rows are snake_case; CoastalCore value types are camelCase and must never be decoded directly from PostgREST. `CoastalSupabase` defines internal `Codable` Row DTOs with `CodingKeys` and converts Row ⇄ CoastalCore value type explicitly.
- **Safety rule:** `species`/`response_protocols` are read-only to volunteers (RLS); guidance is expert-authored, never AI-generated. Bundled JSON remains the offline fallback.
- **Idempotency:** sighting upload is keyed on the client-generated `Sighting.id` (`upsert`), so `SyncQueue` retries never duplicate rows or photos.
- **Secrets:** `Coastal/Config/Secrets.xcconfig` is gitignored; `Coastal/Config/Secrets.example.xcconfig` is committed. The anon key is public-by-design (RLS enforces access) but stays out of git.
- **Build/test command (app), expected `** TEST SUCCEEDED **`:**
  ```bash
  cd /Users/raulriveromartinez/green-bird && xcodegen generate && \
  xcodebuild -project Coastal.xcodeproj -scheme Coastal \
    -destination 'platform=iOS Simulator,name=iPhone 16' test 2>&1 | tail -20
  ```
- **Package test command (CoastalCore / CoastalSupabase):** `cd <pkg> && swift test 2>&1 | tail -8`.
- **Commit after every task.** Match repo style (`feat:`/`test:`/`chore:`/`docs:`). End every commit message with:
  ```
  Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>
  ```
- **Integration tests are gated:** any test hitting the live project is skipped (via `try XCTSkipUnless(...)`) when `SUPABASE_URL`/`SUPABASE_ANON_KEY` are absent from the environment, so a fresh clone / CI still builds and passes.

---

## File Structure

**SQL (new top-level `supabase/` dir; applied by the user against their project)**
- `supabase/migrations/0001_schema.sql` — tables + constraints + indexes.
- `supabase/migrations/0002_rls.sql` — enable RLS + policies + storage bucket + policies.
- `supabase/migrations/0003_content_version.sql` — `content_version` table + bump trigger.
- `supabase/seed/seed_content.sql` — `species` + `response_protocols` + `content_version` seed (generated from bundled JSON).
- `supabase/README.md` — how to apply migrations + seed.

**CoastalCore (Foundation-only) — additions only**
- `CoastalCore/Sources/CoastalCore/Providers/ContentProvider.swift` — `ContentProvider` protocol + `BundledContentProvider`.
- `CoastalCore/Tests/CoastalCoreTests/ContentProviderTests.swift` — stub tests.

**CoastalSupabase (new SPM package at repo root `CoastalSupabase/`)**
- `CoastalSupabase/Package.swift`
- `CoastalSupabase/Sources/CoastalSupabase/SupabaseClientFactory.swift`
- `CoastalSupabase/Sources/CoastalSupabase/Rows/*.swift` — Row DTOs + mapping.
- `CoastalSupabase/Sources/CoastalSupabase/SupabaseAuthProvider.swift`
- `CoastalSupabase/Sources/CoastalSupabase/SupabaseProfileProvider.swift`
- `CoastalSupabase/Sources/CoastalSupabase/SupabaseSightingUploader.swift`
- `CoastalSupabase/Sources/CoastalSupabase/SupabaseContentProvider.swift`
- `CoastalSupabase/Sources/CoastalSupabase/PhotoBytesSource.swift` — protocol the uploader uses to read photo bytes (app's `PhotoStore` conforms).
- `CoastalSupabase/Tests/CoastalSupabaseTests/*.swift` — mapping unit tests + gated integration smoke.

**Coastal (app)**
- `Coastal/Config/Secrets.xcconfig` (gitignored), `Coastal/Config/Secrets.example.xcconfig` (committed).
- `Coastal/Config/SupabaseConfig.swift` — reads URL + anon key from Info.plist.
- `Coastal/App/CoastalApp.swift` — inject real providers (modify).
- `Coastal/App/AppRootView.swift` — session gating (new).
- `Coastal/Features/Auth/SignInView.swift`, `Coastal/Features/Auth/SignInViewModel.swift` (new).
- `Coastal/Content/ContentStore.swift` — fetch+cache+fallback (new).
- `Coastal/Environment/AppEnvironment.swift` — add `contentProvider` key (modify).
- `Coastal/Features/Settings/SettingsView.swift` + `SettingsViewModel.swift` — sign-out (modify).
- `project.yml` — add `CoastalSupabase` dependency, `Secrets.xcconfig`, Info.plist keys (modify).
- `CoastalTests/*` — ContentStore + SignInViewModel + injection tests.

---

## Task 1: SQL schema migration

**Files:**
- Create: `supabase/migrations/0001_schema.sql`
- Create: `supabase/README.md`

**Interfaces:**
- Produces: the table shapes every provider task reads/writes (`profiles`, `volunteer_tasks`, `sightings`, `species`, `response_protocols`).

- [ ] **Step 1: Write the schema migration**

`supabase/migrations/0001_schema.sql`:
```sql
-- Coastal Plan 4 schema. Enum-typed columns stored as text matching
-- CoastalCore enum raw values exactly (see check constraints).

create table if not exists public.profiles (
    id uuid primary key references auth.users(id) on delete cascade,
    display_name text not null,
    email text not null,
    organization_name text not null,
    role text not null default 'volunteer' check (role in ('volunteer')),
    is_admin boolean not null default false,
    updated_at timestamptz not null default now()
);

create table if not exists public.species (
    id text primary key,
    common_name text not null,
    scientific_name text not null,
    category text not null check (category in
        ('turtle','manatee','coral','fish','invasive','bird','plant','jellyfish','ray','other')),
    protected_status text not null check (protected_status in
        ('protected','endangered','invasive','common')),
    traits text[] not null default '{}',
    reference_photo_names text[] not null default '{}',
    protocol_ids text[] not null default '{}'
);

create table if not exists public.response_protocols (
    id text primary key,
    species_id text not null references public.species(id),
    condition text not null check (condition in
        ('healthy','injured','stranded','nesting','bleached','dead','entangled','unknown')),
    urgency text not null check (urgency in ('info','caution','urgent')),
    dos text[] not null default '{}',
    donts text[] not null default '{}',
    contact_name text not null,
    contact_phone text not null
);

create table if not exists public.volunteer_tasks (
    id uuid primary key default gen_random_uuid(),
    title text not null,
    detail text not null,
    due_date timestamptz not null,
    location_name text not null,
    latitude double precision,
    longitude double precision,
    kind text not null check (kind in ('nestSurvey','photoLog','general')),
    status text not null default 'pending' check (status in ('pending','done')),
    assigned_to_user_id uuid not null references auth.users(id) on delete cascade
);
create index if not exists volunteer_tasks_assignee_idx
    on public.volunteer_tasks (assigned_to_user_id, due_date);

create table if not exists public.sightings (
    id uuid primary key,
    reporter_user_id uuid not null references auth.users(id) on delete cascade,
    species_id text,
    condition text not null check (condition in
        ('healthy','injured','stranded','nesting','bleached','dead','entangled','unknown')),
    notes text not null default '',
    latitude double precision,
    longitude double precision,
    "timestamp" timestamptz not null,
    photo_paths text[] not null default '{}',
    shown_protocol_id text,
    created_at timestamptz not null default now()
);
create index if not exists sightings_reporter_idx
    on public.sightings (reporter_user_id, "timestamp" desc);
```

- [ ] **Step 2: Write the apply instructions**

`supabase/README.md`:
```markdown
# Coastal Supabase

Apply in order against your project (SQL editor or `supabase db` CLI):

1. `migrations/0001_schema.sql`
2. `migrations/0002_rls.sql`
3. `migrations/0003_content_version.sql`
4. `seed/seed_content.sql`

Then create the Storage bucket `sighting-photos` (private) if `0002_rls.sql`
did not (it attempts `storage.create_bucket`). Create at least one volunteer
account in Auth and one row in `volunteer_tasks` assigned to it for the
end-to-end check. Set `profiles.is_admin = true` on whichever account edits
content.
```

- [ ] **Step 3: Verify SQL parses (syntax sanity, no DB needed)**

Run: `grep -c 'create table' supabase/migrations/0001_schema.sql`
Expected: `5`

- [ ] **Step 4: Commit**

```bash
git add supabase/migrations/0001_schema.sql supabase/README.md
git commit -m "feat: add Supabase schema migration for Plan 4

Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>"
```

---

## Task 2: RLS policies + storage bucket migration

**Files:**
- Create: `supabase/migrations/0002_rls.sql`

**Interfaces:**
- Consumes: tables from Task 1.
- Produces: the access rules the providers rely on (own-rows-only for volunteers; content read-only; storage path scoping).

- [ ] **Step 1: Write the RLS migration**

`supabase/migrations/0002_rls.sql`:
```sql
alter table public.profiles enable row level security;
alter table public.species enable row level security;
alter table public.response_protocols enable row level security;
alter table public.volunteer_tasks enable row level security;
alter table public.sightings enable row level security;

-- profiles: own row read/update
create policy profiles_select_own on public.profiles
    for select using (id = auth.uid());
create policy profiles_update_own on public.profiles
    for update using (id = auth.uid());

-- content: any authenticated user reads; admins write
create policy species_select_auth on public.species
    for select to authenticated using (true);
create policy species_admin_write on public.species
    for all to authenticated
    using (exists (select 1 from public.profiles p where p.id = auth.uid() and p.is_admin))
    with check (exists (select 1 from public.profiles p where p.id = auth.uid() and p.is_admin));
create policy protocols_select_auth on public.response_protocols
    for select to authenticated using (true);
create policy protocols_admin_write on public.response_protocols
    for all to authenticated
    using (exists (select 1 from public.profiles p where p.id = auth.uid() and p.is_admin))
    with check (exists (select 1 from public.profiles p where p.id = auth.uid() and p.is_admin));

-- tasks: assignee reads own
create policy tasks_select_own on public.volunteer_tasks
    for select using (assigned_to_user_id = auth.uid());

-- sightings: reporter inserts + reads own
create policy sightings_insert_own on public.sightings
    for insert with check (reporter_user_id = auth.uid());
create policy sightings_select_own on public.sightings
    for select using (reporter_user_id = auth.uid());
create policy sightings_update_own on public.sightings
    for update using (reporter_user_id = auth.uid());

-- storage bucket for sighting photos (private)
insert into storage.buckets (id, name, public)
values ('sighting-photos', 'sighting-photos', false)
on conflict (id) do nothing;

-- storage: a user may read/write objects under a path beginning with their uid
create policy sighting_photos_rw on storage.objects
    for all to authenticated
    using (bucket_id = 'sighting-photos'
        and (storage.foldername(name))[1] = auth.uid()::text)
    with check (bucket_id = 'sighting-photos'
        and (storage.foldername(name))[1] = auth.uid()::text);
```

- [ ] **Step 2: Verify policy count**

Run: `grep -c 'create policy' supabase/migrations/0002_rls.sql`
Expected: `11`

- [ ] **Step 3: Commit**

```bash
git add supabase/migrations/0002_rls.sql
git commit -m "feat: add Supabase RLS policies and storage bucket

Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>"
```

---

## Task 3: content_version table + bump trigger; seed generation

**Files:**
- Create: `supabase/migrations/0003_content_version.sql`
- Create: `supabase/seed/seed_content.sql`

**Interfaces:**
- Consumes: tables from Task 1; RLS from Task 2.
- Produces: `content_version.version` read by `SupabaseContentProvider.currentVersion()` (Task 11); seed rows matching the bundled JSON.

- [ ] **Step 1: Write the content_version migration**

`supabase/migrations/0003_content_version.sql`:
```sql
create table if not exists public.content_version (
    id int primary key default 1 check (id = 1),
    version int not null default 1,
    updated_at timestamptz not null default now()
);
alter table public.content_version enable row level security;
create policy content_version_select_auth on public.content_version
    for select to authenticated using (true);

create or replace function public.bump_content_version()
returns trigger language plpgsql as $$
begin
    update public.content_version
       set version = version + 1, updated_at = now()
     where id = 1;
    return null;
end; $$;

create trigger species_bump after insert or update or delete on public.species
    for each statement execute function public.bump_content_version();
create trigger protocols_bump after insert or update or delete on public.response_protocols
    for each statement execute function public.bump_content_version();
```

- [ ] **Step 2: Generate the seed from bundled JSON**

Locate the bundled content JSON the app ships (the files `ContentBundle.loadBundled()` reads). Find them:

Run: `find CoastalCore Coastal -iname '*species*.json' -o -iname '*protocol*.json' | sort`
Expected: the species + protocols JSON resource paths.

Read those JSON files and translate each entry into an `insert` statement. Write `supabase/seed/seed_content.sql` beginning with this header, then one `insert` per species and per protocol, then the version row. Example shape (fill ALL real rows from the JSON — do not abbreviate):
```sql
-- Seeded from bundled ContentBundle JSON. Order: species, then protocols.
insert into public.species
    (id, common_name, scientific_name, category, protected_status, traits, reference_photo_names, protocol_ids)
values
    ('west-indian-manatee','West Indian Manatee','Trichechus manatus','manatee','endangered',
     array['Large grey body','Paddle-shaped tail'], array['manatee1'],
     array['manatee-injured','manatee-unknown'])
    -- ... one row per species from the JSON ...
on conflict (id) do update set
    common_name = excluded.common_name, scientific_name = excluded.scientific_name,
    category = excluded.category, protected_status = excluded.protected_status,
    traits = excluded.traits, reference_photo_names = excluded.reference_photo_names,
    protocol_ids = excluded.protocol_ids;

insert into public.response_protocols
    (id, species_id, condition, urgency, dos, donts, contact_name, contact_phone)
values
    ('manatee-injured','west-indian-manatee','injured','urgent',
     array['Keep your distance','Note the location'],
     array['Do not touch','Do not feed'],
     'FWC Wildlife Alert','888-404-3922')
    -- ... one row per protocol from the JSON ...
on conflict (id) do update set
    species_id = excluded.species_id, condition = excluded.condition, urgency = excluded.urgency,
    dos = excluded.dos, donts = excluded.donts,
    contact_name = excluded.contact_name, contact_phone = excluded.contact_phone;

insert into public.content_version (id, version) values (1, 1)
on conflict (id) do nothing;
```

- [ ] **Step 3: Verify seed row counts match the JSON**

Run: `grep -c "^    ('" supabase/seed/seed_content.sql`
Expected: equals (number of species + number of protocols) in the JSON. If it does not, a row was missed — fix before committing.

- [ ] **Step 4: Commit**

```bash
git add supabase/migrations/0003_content_version.sql supabase/seed/seed_content.sql
git commit -m "feat: add content_version trigger and content seed

Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>"
```

---

## Task 4: `ContentProvider` protocol + `BundledContentProvider` (CoastalCore)

**Files:**
- Create: `CoastalCore/Sources/CoastalCore/Providers/ContentProvider.swift`
- Test: `CoastalCore/Tests/CoastalCoreTests/ContentProviderTests.swift`

**Interfaces:**
- Consumes: existing `ContentBundle` (`loadBundled() throws -> ContentBundle`, `.species`, `.protocols`).
- Produces: `protocol ContentProvider { func currentVersion() async throws -> Int; func fetchContent() async throws -> ContentBundle }`; `struct BundledContentProvider: ContentProvider`. Consumed by `SupabaseContentProvider` (Task 11) and the app `ContentStore`.

- [ ] **Step 1: Write the failing test**

`CoastalCore/Tests/CoastalCoreTests/ContentProviderTests.swift`:
```swift
import XCTest
@testable import CoastalCore

final class ContentProviderTests: XCTestCase {
    func testBundledProviderReturnsVersionZero() async throws {
        let provider = BundledContentProvider()
        let v = try await provider.currentVersion()
        XCTAssertEqual(v, 0)
    }

    func testBundledProviderReturnsBundledContent() async throws {
        let provider = BundledContentProvider()
        let bundle = try await provider.fetchContent()
        let expected = try ContentBundle.loadBundled()
        XCTAssertEqual(bundle.species.count, expected.species.count)
        XCTAssertEqual(bundle.protocols.count, expected.protocols.count)
    }
}
```

- [ ] **Step 2: Run to verify it fails**

Run: `cd CoastalCore && swift test --filter ContentProviderTests 2>&1 | tail -8`
Expected: FAIL — `cannot find 'BundledContentProvider' in scope`.

- [ ] **Step 3: Implement the protocol + stub**

`CoastalCore/Sources/CoastalCore/Providers/ContentProvider.swift`:
```swift
import Foundation

/// Fetches encyclopedia content (species + response protocols). Implemented by
/// a bundled-JSON stub here, by Supabase in CoastalSupabase.
public protocol ContentProvider: Sendable {
    /// Monotonic content version on the server. `0` for the bundled stub.
    func currentVersion() async throws -> Int
    /// Full species + protocols payload.
    func fetchContent() async throws -> ContentBundle
}

/// Offline default: serves the JSON shipped in the app bundle.
public struct BundledContentProvider: ContentProvider {
    public init() {}
    public func currentVersion() async throws -> Int { 0 }
    public func fetchContent() async throws -> ContentBundle {
        try ContentBundle.loadBundled()
    }
}
```

- [ ] **Step 4: Run to verify it passes**

Run: `cd CoastalCore && swift test --filter ContentProviderTests 2>&1 | tail -8`
Expected: PASS (2 tests).

- [ ] **Step 5: Run the full CoastalCore suite + specs (no regressions)**

Run: `cd CoastalCore && swift test 2>&1 | tail -5 && swift run CoastalCoreSpecs 2>&1 | tail -2`
Expected: ≥20 tests pass; `✅ All specs passed`.

- [ ] **Step 6: Commit**

```bash
git add CoastalCore/Sources/CoastalCore/Providers/ContentProvider.swift CoastalCore/Tests/CoastalCoreTests/ContentProviderTests.swift
git commit -m "feat: add ContentProvider protocol + BundledContentProvider

Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>"
```

---

## Task 5: `CoastalSupabase` package scaffold + Row DTOs + mapping

**Files:**
- Create: `CoastalSupabase/Package.swift`
- Create: `CoastalSupabase/Sources/CoastalSupabase/Rows/ProfileRow.swift`
- Create: `CoastalSupabase/Sources/CoastalSupabase/Rows/TaskRow.swift`
- Create: `CoastalSupabase/Sources/CoastalSupabase/Rows/SightingRow.swift`
- Create: `CoastalSupabase/Sources/CoastalSupabase/Rows/SpeciesRow.swift`
- Create: `CoastalSupabase/Sources/CoastalSupabase/Rows/ProtocolRow.swift`
- Test: `CoastalSupabase/Tests/CoastalSupabaseTests/RowMappingTests.swift`

**Interfaces:**
- Consumes: CoastalCore value types + enums.
- Produces: Row DTOs each with `init(from value:)` and `func toValue() -> <ValueType>` (or `toValue() throws`), used by all provider tasks. Exact names: `ProfileRow`, `TaskRow`, `SightingRow`, `SpeciesRow`, `ProtocolRow`.

- [ ] **Step 1: Write the package manifest**

`CoastalSupabase/Package.swift`:
```swift
// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "CoastalSupabase",
    platforms: [.iOS(.v17)],
    products: [.library(name: "CoastalSupabase", targets: ["CoastalSupabase"])],
    dependencies: [
        .package(name: "CoastalCore", path: "../CoastalCore"),
        .package(url: "https://github.com/supabase/supabase-swift.git", from: "2.0.0")
    ],
    targets: [
        .target(name: "CoastalSupabase", dependencies: [
            .product(name: "CoastalCore", package: "CoastalCore"),
            .product(name: "Supabase", package: "supabase-swift")
        ]),
        .testTarget(name: "CoastalSupabaseTests", dependencies: [
            "CoastalSupabase",
            .product(name: "CoastalCore", package: "CoastalCore")
        ])
    ]
)
```

- [ ] **Step 2: Write the failing mapping test**

`CoastalSupabase/Tests/CoastalSupabaseTests/RowMappingTests.swift`:
```swift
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
```

(Note: verify the exact `Species`/`Sighting`/`ResponseProtocol`/`UserProfile`/`VolunteerTask` initializer parameter labels against the CoastalCore sources before running — adjust the test literals if a label differs. Do not change CoastalCore.)

- [ ] **Step 3: Run to verify it fails**

Run: `cd CoastalSupabase && swift test --filter RowMappingTests 2>&1 | tail -8`
Expected: FAIL — Row types not found (and SDK fetch on first build).

- [ ] **Step 4: Implement the Row DTOs**

`CoastalSupabase/Sources/CoastalSupabase/Rows/SpeciesRow.swift`:
```swift
import Foundation
import CoastalCore

struct SpeciesRow: Codable {
    let id: String
    let commonName: String
    let scientificName: String
    let category: String
    let protectedStatus: String
    let traits: [String]
    let referencePhotoNames: [String]
    let protocolIDs: [String]

    enum CodingKeys: String, CodingKey {
        case id
        case commonName = "common_name"
        case scientificName = "scientific_name"
        case category
        case protectedStatus = "protected_status"
        case traits
        case referencePhotoNames = "reference_photo_names"
        case protocolIDs = "protocol_ids"
    }

    init(from s: Species) {
        id = s.id; commonName = s.commonName; scientificName = s.scientificName
        category = s.category.rawValue; protectedStatus = s.protectedStatus.rawValue
        traits = s.traits; referencePhotoNames = s.referencePhotoNames; protocolIDs = s.protocolIDs
    }

    func toValue() throws -> Species {
        guard let cat = SpeciesCategory(rawValue: category) else { throw RowError.badEnum("category", category) }
        guard let status = ProtectedStatus(rawValue: protectedStatus) else { throw RowError.badEnum("protected_status", protectedStatus) }
        return Species(id: id, commonName: commonName, scientificName: scientificName,
                       category: cat, protectedStatus: status, traits: traits,
                       referencePhotoNames: referencePhotoNames, protocolIDs: protocolIDs)
    }
}

enum RowError: Error, Equatable { case badEnum(String, String) }
```

`CoastalSupabase/Sources/CoastalSupabase/Rows/ProtocolRow.swift`:
```swift
import Foundation
import CoastalCore

struct ProtocolRow: Codable {
    let id: String
    let speciesID: String
    let condition: String
    let urgency: String
    let dos: [String]
    let donts: [String]
    let contactName: String
    let contactPhone: String

    enum CodingKeys: String, CodingKey {
        case id
        case speciesID = "species_id"
        case condition, urgency, dos, donts
        case contactName = "contact_name"
        case contactPhone = "contact_phone"
    }

    init(from p: ResponseProtocol) {
        id = p.id; speciesID = p.speciesID; condition = p.condition.rawValue
        urgency = p.urgency.rawValue; dos = p.dos; donts = p.donts
        contactName = p.contactName; contactPhone = p.contactPhone
    }

    func toValue() throws -> ResponseProtocol {
        guard let cond = Condition(rawValue: condition) else { throw RowError.badEnum("condition", condition) }
        guard let urg = UrgencyLevel(rawValue: urgency) else { throw RowError.badEnum("urgency", urgency) }
        return ResponseProtocol(id: id, speciesID: speciesID, condition: cond, urgency: urg,
                                dos: dos, donts: donts, contactName: contactName, contactPhone: contactPhone)
    }
}
```

`CoastalSupabase/Sources/CoastalSupabase/Rows/ProfileRow.swift`:
```swift
import Foundation
import CoastalCore

struct ProfileRow: Codable {
    let id: UUID
    let displayName: String
    let email: String
    let organizationName: String
    let role: String
    let isAdmin: Bool

    enum CodingKeys: String, CodingKey {
        case id
        case displayName = "display_name"
        case email
        case organizationName = "organization_name"
        case role
        case isAdmin = "is_admin"
    }

    init(id: UUID, displayName: String, email: String, organizationName: String, role: String, isAdmin: Bool) {
        self.id = id; self.displayName = displayName; self.email = email
        self.organizationName = organizationName; self.role = role; self.isAdmin = isAdmin
    }

    func toValue() throws -> UserProfile {
        guard let r = VolunteerRole(rawValue: role) else { throw RowError.badEnum("role", role) }
        return UserProfile(id: id, displayName: displayName, email: email,
                           organizationName: organizationName, role: r)
    }
}
```

`CoastalSupabase/Sources/CoastalSupabase/Rows/TaskRow.swift`:
```swift
import Foundation
import CoastalCore

struct TaskRow: Codable {
    let id: UUID
    let title: String
    let detail: String
    let dueDate: Date
    let locationName: String
    let latitude: Double?
    let longitude: Double?
    let kind: String
    let status: String
    let assignedToUserID: UUID

    enum CodingKeys: String, CodingKey {
        case id, title, detail
        case dueDate = "due_date"
        case locationName = "location_name"
        case latitude, longitude, kind, status
        case assignedToUserID = "assigned_to_user_id"
    }

    init(id: UUID, title: String, detail: String, dueDate: Date, locationName: String,
         latitude: Double?, longitude: Double?, kind: String, status: String, assignedToUserID: UUID) {
        self.id = id; self.title = title; self.detail = detail; self.dueDate = dueDate
        self.locationName = locationName; self.latitude = latitude; self.longitude = longitude
        self.kind = kind; self.status = status; self.assignedToUserID = assignedToUserID
    }

    func toValue() throws -> VolunteerTask {
        guard let k = TaskKind(rawValue: kind) else { throw RowError.badEnum("kind", kind) }
        guard let st = TaskStatus(rawValue: status) else { throw RowError.badEnum("status", status) }
        return VolunteerTask(id: id, title: title, detail: detail, dueDate: dueDate,
                             locationName: locationName, latitude: latitude, longitude: longitude,
                             kind: k, status: st, assignedToUserID: assignedToUserID)
    }
}
```

`CoastalSupabase/Sources/CoastalSupabase/Rows/SightingRow.swift`:
```swift
import Foundation
import CoastalCore

struct SightingRow: Codable {
    let id: UUID
    let reporterUserID: UUID
    let speciesID: String?
    let condition: String
    let notes: String
    let latitude: Double?
    let longitude: Double?
    let timestamp: Date
    let photoPaths: [String]
    let shownProtocolID: String?

    enum CodingKeys: String, CodingKey {
        case id
        case reporterUserID = "reporter_user_id"
        case speciesID = "species_id"
        case condition, notes, latitude, longitude, timestamp
        case photoPaths = "photo_paths"
        case shownProtocolID = "shown_protocol_id"
    }

    init(from s: Sighting, reporterUserID: UUID, photoPaths: [String]) {
        id = s.id; self.reporterUserID = reporterUserID; speciesID = s.speciesID
        condition = s.condition.rawValue; notes = s.notes; latitude = s.latitude
        longitude = s.longitude; timestamp = s.timestamp; self.photoPaths = photoPaths
        shownProtocolID = s.shownProtocolID
    }
}
```

- [ ] **Step 5: Run to verify it passes**

Run: `cd CoastalSupabase && swift test --filter RowMappingTests 2>&1 | tail -8`
Expected: PASS (5 tests). (First run resolves `supabase-swift` — allow network.)

- [ ] **Step 6: Commit**

```bash
git add CoastalSupabase/Package.swift CoastalSupabase/Sources CoastalSupabase/Tests
git commit -m "feat: scaffold CoastalSupabase package with Row DTOs + mapping

Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>"
```

---

## Task 6: `SupabaseClientFactory`

**Files:**
- Create: `CoastalSupabase/Sources/CoastalSupabase/SupabaseClientFactory.swift`
- Test: `CoastalSupabase/Tests/CoastalSupabaseTests/ClientFactoryTests.swift`

**Interfaces:**
- Produces: `enum SupabaseClientFactory { static func make(url: URL, anonKey: String) -> SupabaseClient }`. Consumed by all provider constructors + app injection (Task 12).

- [ ] **Step 1: Write the failing test**

`CoastalSupabase/Tests/CoastalSupabaseTests/ClientFactoryTests.swift`:
```swift
import XCTest
import Supabase
@testable import CoastalSupabase

final class ClientFactoryTests: XCTestCase {
    func testMakesClientWithGivenURL() {
        let client = SupabaseClientFactory.make(
            url: URL(string: "https://example.supabase.co")!, anonKey: "anon-key")
        XCTAssertEqual(client.supabaseURL.absoluteString, "https://example.supabase.co")
    }
}
```

- [ ] **Step 2: Run to verify it fails**

Run: `cd CoastalSupabase && swift test --filter ClientFactoryTests 2>&1 | tail -8`
Expected: FAIL — `SupabaseClientFactory` not found.

- [ ] **Step 3: Implement**

`CoastalSupabase/Sources/CoastalSupabase/SupabaseClientFactory.swift`:
```swift
import Foundation
import Supabase

public enum SupabaseClientFactory {
    public static func make(url: URL, anonKey: String) -> SupabaseClient {
        SupabaseClient(supabaseURL: url, supabaseKey: anonKey)
    }
}
```

- [ ] **Step 4: Run to verify it passes**

Run: `cd CoastalSupabase && swift test --filter ClientFactoryTests 2>&1 | tail -8`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add CoastalSupabase/Sources/CoastalSupabase/SupabaseClientFactory.swift CoastalSupabase/Tests/CoastalSupabaseTests/ClientFactoryTests.swift
git commit -m "feat: add SupabaseClientFactory

Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>"
```

---

## Task 7: `SupabaseAuthProvider`

**Files:**
- Create: `CoastalSupabase/Sources/CoastalSupabase/SupabaseAuthProvider.swift`
- Test: `CoastalSupabase/Tests/CoastalSupabaseTests/AuthProviderIntegrationTests.swift`

**Interfaces:**
- Consumes: `SupabaseClient`, CoastalCore `AuthProvider`/`AuthSession`.
- Produces: `public struct SupabaseAuthProvider: AuthProvider` with `init(client: SupabaseClient)`.

- [ ] **Step 1: Implement the provider**

`CoastalSupabase/Sources/CoastalSupabase/SupabaseAuthProvider.swift`:
```swift
import Foundation
import Supabase
import CoastalCore

public struct SupabaseAuthProvider: AuthProvider {
    private let client: SupabaseClient
    public init(client: SupabaseClient) { self.client = client }

    public func currentSession() async -> AuthSession? {
        guard let session = try? await client.auth.session else { return nil }
        return AuthSession(userID: session.user.id, token: session.accessToken)
    }

    public func signIn(email: String, password: String) async throws -> AuthSession {
        let session = try await client.auth.signIn(email: email, password: password)
        return AuthSession(userID: session.user.id, token: session.accessToken)
    }

    public func signOut() async {
        try? await client.auth.signOut()
    }
}
```

(Verify against the installed SDK: in `supabase-swift` 2.x, `client.auth.session` is `async throws` and returns a `Session` with `.user.id: UUID` and `.accessToken: String`; `signIn(email:password:)` returns `Session`. If a symbol differs in the resolved version, adjust the mapping only — keep the `AuthProvider` conformance identical.)

- [ ] **Step 2: Write the gated integration test**

`CoastalSupabase/Tests/CoastalSupabaseTests/AuthProviderIntegrationTests.swift`:
```swift
import XCTest
import Supabase
import CoastalCore
@testable import CoastalSupabase

final class AuthProviderIntegrationTests: XCTestCase {
    private func liveClient() throws -> SupabaseClient {
        let env = ProcessInfo.processInfo.environment
        let urlStr = env["SUPABASE_URL"]; let key = env["SUPABASE_ANON_KEY"]
        try XCTSkipUnless(urlStr != nil && key != nil, "Live Supabase env not set")
        return SupabaseClientFactory.make(url: URL(string: urlStr!)!, anonKey: key!)
    }

    func testSignInThenSessionThenSignOut() async throws {
        let env = ProcessInfo.processInfo.environment
        try XCTSkipUnless(env["SUPABASE_TEST_EMAIL"] != nil && env["SUPABASE_TEST_PASSWORD"] != nil,
                          "Live test credentials not set")
        let provider = SupabaseAuthProvider(client: try liveClient())
        let session = try await provider.signIn(email: env["SUPABASE_TEST_EMAIL"]!,
                                                password: env["SUPABASE_TEST_PASSWORD"]!)
        XCTAssertFalse(session.token.isEmpty)
        let cached = await provider.currentSession()
        XCTAssertEqual(cached?.userID, session.userID)
        await provider.signOut()
        let after = await provider.currentSession()
        XCTAssertNil(after)
    }
}
```

- [ ] **Step 3: Run (skips without live env)**

Run: `cd CoastalSupabase && swift test --filter AuthProviderIntegrationTests 2>&1 | tail -8`
Expected: the test is **skipped** (no env) — build succeeds, 0 failures.

- [ ] **Step 4: Commit**

```bash
git add CoastalSupabase/Sources/CoastalSupabase/SupabaseAuthProvider.swift CoastalSupabase/Tests/CoastalSupabaseTests/AuthProviderIntegrationTests.swift
git commit -m "feat: add SupabaseAuthProvider with gated integration test

Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>"
```

---

## Task 8: `SupabaseProfileProvider`

**Files:**
- Create: `CoastalSupabase/Sources/CoastalSupabase/SupabaseProfileProvider.swift`
- Test: `CoastalSupabase/Tests/CoastalSupabaseTests/ProfileProviderIntegrationTests.swift`

**Interfaces:**
- Consumes: `SupabaseClient`, `ProfileRow`, `TaskRow`, CoastalCore `ProfileProvider`.
- Produces: `public struct SupabaseProfileProvider: ProfileProvider` with `init(client: SupabaseClient)`.

- [ ] **Step 1: Implement**

`CoastalSupabase/Sources/CoastalSupabase/SupabaseProfileProvider.swift`:
```swift
import Foundation
import Supabase
import CoastalCore

public struct SupabaseProfileProvider: ProfileProvider {
    private let client: SupabaseClient
    public init(client: SupabaseClient) { self.client = client }

    public func profile(for userID: UUID) async throws -> UserProfile {
        let row: ProfileRow = try await client
            .from("profiles")
            .select()
            .eq("id", value: userID)
            .single()
            .execute()
            .value
        return try row.toValue()
    }

    public func assignedTasks(for userID: UUID) async throws -> [VolunteerTask] {
        let rows: [TaskRow] = try await client
            .from("volunteer_tasks")
            .select()
            .eq("assigned_to_user_id", value: userID)
            .order("due_date", ascending: true)
            .execute()
            .value
        return try rows.map { try $0.toValue() }
    }
}
```

(The PostgREST decoder needs ISO8601 date handling for `due_date`. supabase-swift 2.x decodes timestamptz via its default configured `JSONDecoder`. If `due_date` fails to decode in the live test, set the decoder strategy at call site per the SDK's `execute(options:)` / configured decoder — do not change `TaskRow`'s keys.)

- [ ] **Step 2: Write the gated integration test**

`CoastalSupabase/Tests/CoastalSupabaseTests/ProfileProviderIntegrationTests.swift`:
```swift
import XCTest
import Supabase
import CoastalCore
@testable import CoastalSupabase

final class ProfileProviderIntegrationTests: XCTestCase {
    func testFetchProfileAndTasksForSignedInUser() async throws {
        let env = ProcessInfo.processInfo.environment
        try XCTSkipUnless(env["SUPABASE_URL"] != nil && env["SUPABASE_ANON_KEY"] != nil
                          && env["SUPABASE_TEST_EMAIL"] != nil && env["SUPABASE_TEST_PASSWORD"] != nil,
                          "Live env/credentials not set")
        let client = SupabaseClientFactory.make(url: URL(string: env["SUPABASE_URL"]!)!,
                                                anonKey: env["SUPABASE_ANON_KEY"]!)
        let auth = SupabaseAuthProvider(client: client)
        let session = try await auth.signIn(email: env["SUPABASE_TEST_EMAIL"]!,
                                            password: env["SUPABASE_TEST_PASSWORD"]!)
        let profiles = SupabaseProfileProvider(client: client)
        let profile = try await profiles.profile(for: session.userID)
        XCTAssertFalse(profile.displayName.isEmpty)
        let tasks = try await profiles.assignedTasks(for: session.userID)
        XCTAssertTrue(tasks.allSatisfy { $0.assignedToUserID == session.userID })
        await auth.signOut()
    }
}
```

- [ ] **Step 3: Run (skips without live env)**

Run: `cd CoastalSupabase && swift test --filter ProfileProviderIntegrationTests 2>&1 | tail -8`
Expected: skipped; build + 0 failures.

- [ ] **Step 4: Commit**

```bash
git add CoastalSupabase/Sources/CoastalSupabase/SupabaseProfileProvider.swift CoastalSupabase/Tests/CoastalSupabaseTests/ProfileProviderIntegrationTests.swift
git commit -m "feat: add SupabaseProfileProvider with gated integration test

Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>"
```

---

## Task 9: `SupabaseSightingUploader` (Storage + idempotent upsert)

**Files:**
- Create: `CoastalSupabase/Sources/CoastalSupabase/PhotoBytesSource.swift`
- Create: `CoastalSupabase/Sources/CoastalSupabase/SupabaseSightingUploader.swift`
- Test: `CoastalSupabase/Tests/CoastalSupabaseTests/SightingUploaderIntegrationTests.swift`

**Interfaces:**
- Consumes: `SupabaseClient`, `SightingRow`, CoastalCore `SightingUploader`/`Sighting`.
- Produces: `public protocol PhotoBytesSource: Sendable { func data(named: String) -> Data? }`; `public struct SupabaseSightingUploader: SightingUploader` with `init(client: SupabaseClient, reporterUserID: @escaping @Sendable () async -> UUID?, photos: PhotoBytesSource)`.

- [ ] **Step 1: Implement the photo-bytes seam**

`CoastalSupabase/Sources/CoastalSupabase/PhotoBytesSource.swift`:
```swift
import Foundation

/// Reads photo bytes by local filename. The app's PhotoStore conforms to this.
public protocol PhotoBytesSource: Sendable {
    func data(named name: String) -> Data?
}
```

- [ ] **Step 2: Implement the uploader**

`CoastalSupabase/Sources/CoastalSupabase/SupabaseSightingUploader.swift`:
```swift
import Foundation
import Supabase
import CoastalCore

public struct SupabaseSightingUploader: SightingUploader {
    private let client: SupabaseClient
    private let reporterUserID: @Sendable () async -> UUID?
    private let photos: PhotoBytesSource
    private let bucket = "sighting-photos"

    public init(client: SupabaseClient,
                reporterUserID: @escaping @Sendable () async -> UUID?,
                photos: PhotoBytesSource) {
        self.client = client
        self.reporterUserID = reporterUserID
        self.photos = photos
    }

    public func upload(_ sighting: Sighting) async throws {
        guard let uid = await reporterUserID() else { throw UploaderError.notSignedIn }

        var paths: [String] = []
        for name in sighting.photoFilenames {
            let path = "\(uid.uuidString)/\(sighting.id.uuidString)/\(name)"
            if let bytes = photos.data(named: name) {
                _ = try await client.storage.from(bucket).upload(
                    path: path, file: bytes,
                    options: FileOptions(contentType: "image/jpeg", upsert: true))
            }
            paths.append(path)
        }

        let row = SightingRow(from: sighting, reporterUserID: uid, photoPaths: paths)
        try await client.from("sightings").upsert(row, onConflict: "id").execute()
    }

    enum UploaderError: Error { case notSignedIn }
}
```

(Verify the 2.x Storage `upload(path:file:options:)` signature and `FileOptions(contentType:upsert:)` against the resolved SDK; adjust call shape only if the symbol differs. `from(...).upsert(_:onConflict:)` encodes the `Encodable` row to JSON.)

- [ ] **Step 3: Write the gated integration test**

`CoastalSupabase/Tests/CoastalSupabaseTests/SightingUploaderIntegrationTests.swift`:
```swift
import XCTest
import Supabase
import CoastalCore
@testable import CoastalSupabase

private struct InMemoryPhotos: PhotoBytesSource {
    let map: [String: Data]
    func data(named name: String) -> Data? { map[name] }
}

final class SightingUploaderIntegrationTests: XCTestCase {
    func testUploadIsIdempotent() async throws {
        let env = ProcessInfo.processInfo.environment
        try XCTSkipUnless(env["SUPABASE_URL"] != nil && env["SUPABASE_ANON_KEY"] != nil
                          && env["SUPABASE_TEST_EMAIL"] != nil && env["SUPABASE_TEST_PASSWORD"] != nil,
                          "Live env/credentials not set")
        let client = SupabaseClientFactory.make(url: URL(string: env["SUPABASE_URL"]!)!,
                                                anonKey: env["SUPABASE_ANON_KEY"]!)
        let auth = SupabaseAuthProvider(client: client)
        let session = try await auth.signIn(email: env["SUPABASE_TEST_EMAIL"]!,
                                            password: env["SUPABASE_TEST_PASSWORD"]!)
        let photos = InMemoryPhotos(map: ["p.jpg": Data([0xFF, 0xD8, 0xFF])])
        let uploader = SupabaseSightingUploader(
            client: client, reporterUserID: { session.userID }, photos: photos)
        let sighting = Sighting(id: UUID(), speciesID: nil, condition: .unknown, notes: "smoke",
                                latitude: 25.71, longitude: -80.16, timestamp: Date(),
                                photoFilenames: ["p.jpg"], shownProtocolID: nil, syncStatus: .pending)
        try await uploader.upload(sighting)
        try await uploader.upload(sighting)  // second time must not throw/duplicate
        await auth.signOut()
    }
}
```

- [ ] **Step 4: Run (skips without live env)**

Run: `cd CoastalSupabase && swift test --filter SightingUploaderIntegrationTests 2>&1 | tail -8`
Expected: skipped; build + 0 failures.

- [ ] **Step 5: Commit**

```bash
git add CoastalSupabase/Sources/CoastalSupabase/PhotoBytesSource.swift CoastalSupabase/Sources/CoastalSupabase/SupabaseSightingUploader.swift CoastalSupabase/Tests/CoastalSupabaseTests/SightingUploaderIntegrationTests.swift
git commit -m "feat: add SupabaseSightingUploader with idempotent upsert + storage

Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>"
```

---

## Task 10: `SupabaseContentProvider`

**Files:**
- Create: `CoastalSupabase/Sources/CoastalSupabase/SupabaseContentProvider.swift`
- Test: `CoastalSupabase/Tests/CoastalSupabaseTests/ContentProviderIntegrationTests.swift`

**Interfaces:**
- Consumes: `SupabaseClient`, `SpeciesRow`, `ProtocolRow`, CoastalCore `ContentProvider`/`ContentBundle`.
- Produces: `public struct SupabaseContentProvider: ContentProvider` with `init(client: SupabaseClient)`.

- [ ] **Step 1: Implement**

`CoastalSupabase/Sources/CoastalSupabase/SupabaseContentProvider.swift`:
```swift
import Foundation
import Supabase
import CoastalCore

public struct SupabaseContentProvider: ContentProvider {
    private struct VersionRow: Decodable { let version: Int }
    private let client: SupabaseClient
    public init(client: SupabaseClient) { self.client = client }

    public func currentVersion() async throws -> Int {
        let row: VersionRow = try await client
            .from("content_version").select("version").single().execute().value
        return row.version
    }

    public func fetchContent() async throws -> ContentBundle {
        let speciesRows: [SpeciesRow] = try await client
            .from("species").select().execute().value
        let protocolRows: [ProtocolRow] = try await client
            .from("response_protocols").select().execute().value
        return ContentBundle(species: try speciesRows.map { try $0.toValue() },
                             protocols: try protocolRows.map { try $0.toValue() })
    }
}
```

(Verify `ContentBundle`'s memberwise init label order against the CoastalCore source; adjust to match.)

- [ ] **Step 2: Write the gated integration test**

`CoastalSupabase/Tests/CoastalSupabaseTests/ContentProviderIntegrationTests.swift`:
```swift
import XCTest
import Supabase
import CoastalCore
@testable import CoastalSupabase

final class ContentProviderIntegrationTests: XCTestCase {
    func testFetchContentAndVersion() async throws {
        let env = ProcessInfo.processInfo.environment
        try XCTSkipUnless(env["SUPABASE_URL"] != nil && env["SUPABASE_ANON_KEY"] != nil
                          && env["SUPABASE_TEST_EMAIL"] != nil && env["SUPABASE_TEST_PASSWORD"] != nil,
                          "Live env/credentials not set")
        let client = SupabaseClientFactory.make(url: URL(string: env["SUPABASE_URL"]!)!,
                                                anonKey: env["SUPABASE_ANON_KEY"]!)
        let auth = SupabaseAuthProvider(client: client)
        _ = try await auth.signIn(email: env["SUPABASE_TEST_EMAIL"]!,
                                  password: env["SUPABASE_TEST_PASSWORD"]!)
        let content = SupabaseContentProvider(client: client)
        let version = try await content.currentVersion()
        XCTAssertGreaterThanOrEqual(version, 1)
        let bundle = try await content.fetchContent()
        XCTAssertFalse(bundle.species.isEmpty)
        XCTAssertFalse(bundle.protocols.isEmpty)
        await auth.signOut()
    }
}
```

- [ ] **Step 3: Run (skips without live env)**

Run: `cd CoastalSupabase && swift test 2>&1 | tail -8`
Expected: all CoastalSupabase tests build; mapping tests pass; integration tests skipped; 0 failures.

- [ ] **Step 4: Commit**

```bash
git add CoastalSupabase/Sources/CoastalSupabase/SupabaseContentProvider.swift CoastalSupabase/Tests/CoastalSupabaseTests/ContentProviderIntegrationTests.swift
git commit -m "feat: add SupabaseContentProvider with gated integration test

Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>"
```

---

## Task 11: App `ContentStore` (fetch + cache + bundled fallback)

**Files:**
- Create: `Coastal/Content/ContentStore.swift`
- Modify: `Coastal/Environment/AppEnvironment.swift`
- Test: `CoastalTests/ContentStoreTests.swift`

**Interfaces:**
- Consumes: CoastalCore `ContentProvider`/`BundledContentProvider`/`ContentBundle`.
- Produces: `@MainActor final class ContentStore` with `func resolvedBundle(using provider: ContentProvider) async -> ContentBundle`; caches the latest fetched bundle + version to the app container (JSON file), falls back to bundled JSON on any failure. Adds `EnvironmentValues.contentProvider` (default `BundledContentProvider()`).

- [ ] **Step 1: Add the environment key**

In `Coastal/Environment/AppEnvironment.swift`, add (mirroring the existing keys):
```swift
private struct ContentProviderKey: EnvironmentKey {
    static let defaultValue: ContentProvider = BundledContentProvider()
}
extension EnvironmentValues {
    var contentProvider: ContentProvider {
        get { self[ContentProviderKey.self] }
        set { self[ContentProviderKey.self] = newValue }
    }
}
```

- [ ] **Step 2: Write the failing test**

`CoastalTests/ContentStoreTests.swift`:
```swift
import XCTest
import CoastalCore
@testable import Coastal

private struct FailingContentProvider: ContentProvider {
    func currentVersion() async throws -> Int { throw URLError(.notConnectedToInternet) }
    func fetchContent() async throws -> ContentBundle { throw URLError(.notConnectedToInternet) }
}

private struct FixedContentProvider: ContentProvider {
    let version: Int
    let bundle: ContentBundle
    func currentVersion() async throws -> Int { version }
    func fetchContent() async throws -> ContentBundle { bundle }
}

final class ContentStoreTests: XCTestCase {
    @MainActor
    func testFallsBackToBundledWhenProviderFails() async throws {
        let store = ContentStore(cacheURL: Self.tempCache())
        let bundle = await store.resolvedBundle(using: FailingContentProvider())
        let bundled = try ContentBundle.loadBundled()
        XCTAssertEqual(bundle.species.count, bundled.species.count)
    }

    @MainActor
    func testFetchesAndCachesWhenVersionNewer() async throws {
        let url = Self.tempCache()
        let one = Species(id: "x", commonName: "X", scientificName: "Xx", category: .other,
                          protectedStatus: .common, traits: [], referencePhotoNames: [], protocolIDs: [])
        let provider = FixedContentProvider(version: 99, bundle: ContentBundle(species: [one], protocols: []))
        let store = ContentStore(cacheURL: url)
        let bundle = await store.resolvedBundle(using: provider)
        XCTAssertEqual(bundle.species.map(\.id), ["x"])
        // second store reading the same cache, provider now failing → serves cache (version 99)
        let store2 = ContentStore(cacheURL: url)
        let cached = await store2.resolvedBundle(using: FailingContentProvider())
        XCTAssertEqual(cached.species.map(\.id), ["x"])
    }

    private static func tempCache() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID()).json")
    }
}
```

(Confirm `ContentBundle`'s init label order and that it is `Codable`; if not `Codable`, cache a small DTO instead — keep the public `resolvedBundle` signature identical.)

- [ ] **Step 3: Run to verify it fails**

Run the app build/test command (Global Constraints). Expected: FAIL — `ContentStore` not found.

- [ ] **Step 4: Implement**

`Coastal/Content/ContentStore.swift`:
```swift
import Foundation
import CoastalCore

/// Resolves the encyclopedia ContentBundle: serves a fresh server fetch when the
/// server version is newer than the local cache, otherwise the cache, and the
/// app-bundled JSON whenever the network/provider fails.
@MainActor
final class ContentStore {
    private struct Cached: Codable { let version: Int; let bundle: ContentBundle }
    private let cacheURL: URL

    init(cacheURL: URL = ContentStore.defaultCacheURL()) { self.cacheURL = cacheURL }

    func resolvedBundle(using provider: ContentProvider) async -> ContentBundle {
        let cached = loadCache()
        do {
            let serverVersion = try await provider.currentVersion()
            if let cached, cached.version >= serverVersion { return cached.bundle }
            let fresh = try await provider.fetchContent()
            saveCache(Cached(version: serverVersion, bundle: fresh))
            return fresh
        } catch {
            if let cached { return cached.bundle }
            return (try? ContentBundle.loadBundled()) ?? ContentBundle(species: [], protocols: [])
        }
    }

    private func loadCache() -> Cached? {
        guard let data = try? Data(contentsOf: cacheURL) else { return nil }
        return try? JSONDecoder().decode(Cached.self, from: data)
    }
    private func saveCache(_ c: Cached) {
        guard let data = try? JSONEncoder().encode(c) else { return }
        try? data.write(to: cacheURL, options: .atomic)
    }
    static func defaultCacheURL() -> URL {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("coastal-content.json")
    }
}
```

(If `ContentBundle`/`Species`/`ResponseProtocol` are not all `Codable`, the build will tell you; in that case encode a flat DTO `{version, species:[SpeciesRow-like], protocols:[...]}` here in the app layer. Keep `resolvedBundle` identical.)

- [ ] **Step 5: Run to verify it passes**

Run the app build/test command. Expected: `** TEST SUCCEEDED **`; the 2 new ContentStore tests pass; all Plan-3 tests still pass.

- [ ] **Step 6: Commit**

```bash
git add Coastal/Content/ContentStore.swift Coastal/Environment/AppEnvironment.swift CoastalTests/ContentStoreTests.swift
git commit -m "feat: add ContentStore with server fetch, cache, and bundled fallback

Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>"
```

---

## Task 12: Secrets config + `CoastalSupabase` dependency + provider injection

**Files:**
- Create: `Coastal/Config/Secrets.example.xcconfig`
- Create: `Coastal/Config/SupabaseConfig.swift`
- Modify: `.gitignore`
- Modify: `project.yml`
- Modify: `Coastal/App/CoastalApp.swift`
- Test: `CoastalTests/SupabaseConfigTests.swift`

**Interfaces:**
- Consumes: `SupabaseClientFactory`, the four Supabase providers, `ContentStore`, `PhotoStore`.
- Produces: `enum SupabaseConfig { static func load() -> (url: URL, anonKey: String)? }`; app injects real providers via environment.

- [ ] **Step 1: Add secrets example + gitignore + xcconfig**

`Coastal/Config/Secrets.example.xcconfig`:
```
// Copy to Secrets.xcconfig (gitignored) and fill in. Anon key is public-by-design (RLS enforces access).
SUPABASE_URL = https:/$()/YOUR-PROJECT.supabase.co
SUPABASE_ANON_KEY = your-anon-key
```

Add to `.gitignore`:
```
Coastal/Config/Secrets.xcconfig
```

Create `Coastal/Config/Secrets.xcconfig` locally (NOT committed) by copying the example — the implementer leaves real values to the user; for the build to proceed, write placeholder values so Info.plist resolves:
```
SUPABASE_URL = https:/$()/placeholder.supabase.co
SUPABASE_ANON_KEY = placeholder
```

- [ ] **Step 2: Wire xcconfig + Info.plist in project.yml**

In `project.yml`, under the `Coastal` target, add the config file and Info.plist entries (merge with existing settings; do not remove Plan-2/3 keys):
```yaml
    configFiles:
      Debug: Coastal/Config/Secrets.xcconfig
      Release: Coastal/Config/Secrets.xcconfig
    info:
      properties:
        SUPABASE_URL: $(SUPABASE_URL)
        SUPABASE_ANON_KEY: $(SUPABASE_ANON_KEY)
    dependencies:
      - package: CoastalSupabase
```
And register the local package at the top level of `project.yml`:
```yaml
packages:
  CoastalCore:
    path: CoastalCore
  CoastalSupabase:
    path: CoastalSupabase
```
(Preserve the existing `CoastalCore` package entry and existing Info.plist usage-description keys.)

- [ ] **Step 3: Write the failing config test**

`CoastalTests/SupabaseConfigTests.swift`:
```swift
import XCTest
@testable import Coastal

final class SupabaseConfigTests: XCTestCase {
    func testLoadReturnsNilForPlaceholder() {
        // With placeholder Info.plist values, load() treats them as unconfigured.
        let result = SupabaseConfig.load()
        // Placeholder host is rejected; real values make this non-nil.
        if let r = result { XCTAssertNotEqual(r.url.host, "placeholder.supabase.co") }
    }
}
```

- [ ] **Step 4: Implement `SupabaseConfig`**

`Coastal/Config/SupabaseConfig.swift`:
```swift
import Foundation

enum SupabaseConfig {
    static func load() -> (url: URL, anonKey: String)? {
        let info = Bundle.main.infoDictionary
        guard let urlStr = info?["SUPABASE_URL"] as? String,
              let key = info?["SUPABASE_ANON_KEY"] as? String,
              let url = URL(string: urlStr),
              let host = url.host, host != "placeholder.supabase.co",
              key != "placeholder", !key.isEmpty else { return nil }
        return (url, key)
    }
}
```

- [ ] **Step 5: Inject real providers in `CoastalApp`**

Modify `Coastal/App/CoastalApp.swift` so the `WindowGroup` content uses Supabase providers when configured, falling back to stubs otherwise. Replace the body's environment injection with:
```swift
import SwiftUI
import SwiftData
import CoastalCore
import CoastalSupabase

@main
struct CoastalApp: App {
    let modelContainer: ModelContainer = { /* unchanged from Plan 3 */ }()

    private let auth: AuthProvider
    private let profiles: ProfileProvider
    private let uploader: SightingUploader
    private let content: ContentProvider
    private let photoStore = PhotoStore()

    init() {
        if let cfg = SupabaseConfig.load() {
            let client = SupabaseClientFactory.make(url: cfg.url, anonKey: cfg.anonKey)
            let authProvider = SupabaseAuthProvider(client: client)
            auth = authProvider
            profiles = SupabaseProfileProvider(client: client)
            uploader = SupabaseSightingUploader(
                client: client,
                reporterUserID: { await authProvider.currentSession()?.userID },
                photos: photoStore)
            content = SupabaseContentProvider(client: client)
        } else {
            auth = StubAuthProvider()
            profiles = StubProfileProvider()
            uploader = LocalSightingUploader()
            content = BundledContentProvider()
        }
    }

    var body: some Scene {
        WindowGroup {
            AppRootView()
                .environment(\.authProvider, auth)
                .environment(\.profileProvider, profiles)
                .environment(\.sightingUploader, uploader)
                .environment(\.speciesClassifier, NoopSpeciesClassifier())
                .environment(\.contentProvider, content)
        }
        .modelContainer(modelContainer)
    }
}
```
Also make `PhotoStore` conform to `PhotoBytesSource` (it already has `data(named:)`): add `import CoastalSupabase` and `extension PhotoStore: PhotoBytesSource {}` in `Coastal/Services/PhotoStore.swift` (verify the existing method signature is `func data(named name: String) -> Data?`; if it differs, add a conforming method that delegates).
(`AppRootView` lands in Task 13; until then this won't compile — Task 12 and 13 may be committed together if needed, but prefer to add a temporary `AppRootView` typealias to `RootView` here and replace it in Task 13. To keep Task 12 self-contained, temporarily use `RootView()` in place of `AppRootView()`, then switch to `AppRootView()` in Task 13.)

- [ ] **Step 6: Run build/test**

Run the app build/test command. Expected: `** TEST SUCCEEDED **`; app uses stub providers (placeholder secrets → `load()` returns nil), all Plan-3 + new tests pass.

- [ ] **Step 7: Commit**

```bash
git add Coastal/Config/Secrets.example.xcconfig Coastal/Config/SupabaseConfig.swift .gitignore project.yml Coastal/App/CoastalApp.swift Coastal/Services/PhotoStore.swift CoastalTests/SupabaseConfigTests.swift
git commit -m "feat: wire CoastalSupabase package, secrets config, and provider injection

Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>"
```

---

## Task 13: `SignInView` + root session gating + sign-out

**Files:**
- Create: `Coastal/App/AppRootView.swift`
- Create: `Coastal/Features/Auth/SignInViewModel.swift`
- Create: `Coastal/Features/Auth/SignInView.swift`
- Modify: `Coastal/App/CoastalApp.swift` (use `AppRootView()`)
- Modify: `Coastal/Features/Settings/SettingsView.swift` + `Coastal/Features/Settings/SettingsViewModel.swift`
- Test: `CoastalTests/SignInViewModelTests.swift`

**Interfaces:**
- Consumes: `AuthProvider`, the resolved `ContentBundle` (via `ContentStore` + `contentProvider`), `RootView`.
- Produces: `AppRootView` (session-gated root); `@MainActor @Observable final class SignInViewModel` with `email`, `password`, `errorMessage`, `isSubmitting`, `func signIn(using:) async -> AuthSession?`.

- [ ] **Step 1: Write the failing SignInViewModel test**

`CoastalTests/SignInViewModelTests.swift`:
```swift
import XCTest
import CoastalCore
@testable import Coastal

private struct OKAuth: AuthProvider {
    func currentSession() async -> AuthSession? { nil }
    func signIn(email: String, password: String) async throws -> AuthSession {
        AuthSession(userID: UUID(), token: "t")
    }
    func signOut() async {}
}
private struct FailAuth: AuthProvider {
    struct Bad: Error {}
    func currentSession() async -> AuthSession? { nil }
    func signIn(email: String, password: String) async throws -> AuthSession { throw Bad() }
    func signOut() async {}
}

final class SignInViewModelTests: XCTestCase {
    @MainActor func testSuccessReturnsSession() async {
        let vm = SignInViewModel(); vm.email = "m@x.org"; vm.password = "pw"
        let session = await vm.signIn(using: OKAuth())
        XCTAssertNotNil(session)
        XCTAssertNil(vm.errorMessage)
        XCTAssertFalse(vm.isSubmitting)
    }
    @MainActor func testFailureSetsErrorMessage() async {
        let vm = SignInViewModel(); vm.email = "m@x.org"; vm.password = "bad"
        let session = await vm.signIn(using: FailAuth())
        XCTAssertNil(session)
        XCTAssertNotNil(vm.errorMessage)
        XCTAssertFalse(vm.isSubmitting)
    }
}
```

- [ ] **Step 2: Run to verify it fails**

Run the app build/test command. Expected: FAIL — `SignInViewModel` not found.

- [ ] **Step 3: Implement the view model**

`Coastal/Features/Auth/SignInViewModel.swift`:
```swift
import Foundation
import CoastalCore

@MainActor @Observable final class SignInViewModel {
    var email = ""
    var password = ""
    var errorMessage: String?
    var isSubmitting = false

    func signIn(using auth: AuthProvider) async -> AuthSession? {
        isSubmitting = true; errorMessage = nil
        defer { isSubmitting = false }
        do { return try await auth.signIn(email: email, password: password) }
        catch { errorMessage = "Sign-in failed. Check your email and password."; return nil }
    }
}
```

- [ ] **Step 4: Implement the sign-in view**

`Coastal/Features/Auth/SignInView.swift`:
```swift
import SwiftUI
import CoastalCore

struct SignInView: View {
    @Environment(\.authProvider) private var auth
    @State private var model = SignInViewModel()
    var onSignedIn: (AuthSession) -> Void

    var body: some View {
        ZStack {
            Theme.sand.ignoresSafeArea()
            VStack(spacing: 16) {
                Text("Coastal").font(AppFont.largeTitle)
                Text("Sign in to continue").font(AppFont.body).foregroundStyle(.secondary)
                TextField("Email", text: $model.email)
                    .textContentType(.emailAddress).keyboardType(.emailAddress)
                    .autocorrectionDisabled().textInputAutocapitalization(.never)
                    .textFieldStyle(.roundedBorder)
                SecureField("Password", text: $model.password)
                    .textContentType(.password).textFieldStyle(.roundedBorder)
                if let err = model.errorMessage {
                    Text(err).font(AppFont.caption).foregroundStyle(.red)
                }
                Button {
                    Task { if let s = await model.signIn(using: auth) { onSignedIn(s) } }
                } label: {
                    if model.isSubmitting { ProgressView() }
                    else { Text("Sign in").frame(maxWidth: .infinity) }
                }
                .buttonStyle(.borderedProminent).tint(Theme.oceanTeal)
                .disabled(model.isSubmitting || model.email.isEmpty || model.password.isEmpty)
            }
            .padding(24)
        }
    }
}
```

- [ ] **Step 5: Implement the session-gated root**

`Coastal/App/AppRootView.swift`:
```swift
import SwiftUI
import CoastalCore

struct AppRootView: View {
    @Environment(\.authProvider) private var auth
    @Environment(\.contentProvider) private var contentProvider

    @State private var session: AuthSession?
    @State private var didCheck = false
    @State private var contentBundle = ContentBundle(species: [], protocols: [])
    @State private var contentStore = ContentStore()

    var body: some View {
        Group {
            if !didCheck {
                ProgressView().task {
                    session = await auth.currentSession()
                    contentBundle = await contentStore.resolvedBundle(using: contentProvider)
                    didCheck = true
                }
            } else if session == nil {
                SignInView(onSignedIn: { newSession in
                    session = newSession
                    Task { contentBundle = await contentStore.resolvedBundle(using: contentProvider) }
                })
            } else {
                RootView()
                    .environment(\.contentBundle, contentBundle)
                    .environment(\.onSignOut, { session = nil })
            }
        }
    }
}
```
Add the sign-out environment key in `Coastal/Environment/AppEnvironment.swift`:
```swift
private struct OnSignOutKey: EnvironmentKey { static let defaultValue: @MainActor () -> Void = {} }
extension EnvironmentValues {
    var onSignOut: @MainActor () -> Void {
        get { self[OnSignOutKey.self] }
        set { self[OnSignOutKey.self] = newValue }
    }
}
```

- [ ] **Step 6: Add sign-out to Settings**

In `Coastal/Features/Settings/SettingsViewModel.swift` add:
```swift
func signOut(using auth: AuthProvider, onSignOut: @MainActor () -> Void) async {
    await auth.signOut()
    onSignOut()
}
```
In `Coastal/Features/Settings/SettingsView.swift` add an `@Environment(\.authProvider) private var auth`, `@Environment(\.onSignOut) private var onSignOut`, and a button in a new section:
```swift
Section {
    Button(role: .destructive) {
        Task { await model.signOut(using: auth, onSignOut: onSignOut) }
    } label: { Text("Sign out") }
}
```

- [ ] **Step 7: Point the app at `AppRootView`**

In `Coastal/App/CoastalApp.swift`, change the `WindowGroup` content from `RootView()`/temporary to `AppRootView()` (remove the Task-12 temporary).

- [ ] **Step 8: Run to verify it passes**

Run the app build/test command. Expected: `** TEST SUCCEEDED **`; the 2 SignInViewModel tests pass; all prior tests pass. (With placeholder secrets, `StubAuthProvider.currentSession()` returns a session so the app still lands on the tab UI — sign-in path is exercised by the unit tests.)

- [ ] **Step 9: Commit**

```bash
git add Coastal/App/AppRootView.swift Coastal/Features/Auth Coastal/App/CoastalApp.swift Coastal/Environment/AppEnvironment.swift Coastal/Features/Settings CoastalTests/SignInViewModelTests.swift
git commit -m "feat: add sign-in screen, session gating, and sign-out

Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>"
```

---

## Task 14: Full verification + live end-to-end run

**Files:** none (verification only; may add a screenshot under `docs/checkpoints/`).

- [ ] **Step 1: CoastalCore suite + specs**

Run: `cd CoastalCore && swift test 2>&1 | tail -5 && swift run CoastalCoreSpecs 2>&1 | tail -2`
Expected: ≥20 tests pass; `✅ All specs passed`.

- [ ] **Step 2: CoastalSupabase suite (integration skipped without env)**

Run: `cd CoastalSupabase && swift test 2>&1 | tail -8`
Expected: mapping/factory tests pass; integration tests skipped; 0 failures.

- [ ] **Step 3: App suite (clean)**

Run: `cd /Users/raulriveromartinez/green-bird && xcodegen generate && xcodebuild -project Coastal.xcodeproj -scheme Coastal -destination 'platform=iOS Simulator,name=iPhone 16' clean test 2>&1 | tail -20`
Expected: `** TEST SUCCEEDED **`.

- [ ] **Step 4: Apply SQL + provide secrets (USER STEP — pause and request)**

Stop and ask the user to: (a) apply `supabase/migrations/*` + `supabase/seed/seed_content.sql` to their project; (b) create the `sighting-photos` bucket if not created by `0002`; (c) create a test volunteer account + one assigned task; (d) paste real `SUPABASE_URL` + `SUPABASE_ANON_KEY` into `Coastal/Config/Secrets.xcconfig`; (e) export `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `SUPABASE_TEST_EMAIL`, `SUPABASE_TEST_PASSWORD` for the gated integration tests. Do not fabricate credentials.

- [ ] **Step 5: Run gated integration tests against the live project**

Run: `cd CoastalSupabase && SUPABASE_URL=... SUPABASE_ANON_KEY=... SUPABASE_TEST_EMAIL=... SUPABASE_TEST_PASSWORD=... swift test 2>&1 | tail -12`
Expected: integration tests now execute and pass (sign-in, profile+tasks, idempotent sighting upload, content+version).

- [ ] **Step 6: Manual end-to-end in the simulator**

With real secrets in `Secrets.xcconfig`, build/install/launch (per Plan 3's run recipe — use the freshest DerivedData `Coastal.app`). Verify: launch shows **Sign-in** → sign in with the test account → Home shows the **real assigned task(s)** → report a sighting (photo + `25.71, -80.16`) → Save → Log shows it **Pending** → Settings → **Sync now** → row + photo appear in Supabase, badge flips **Synced** → content renders from the server → **Sign out** returns to Sign-in. Screenshot the signed-in Home to `docs/checkpoints/plan-4-home.png`.

- [ ] **Step 7: Commit verification artifact (if added)**

```bash
git add docs/checkpoints/plan-4-home.png
git commit -m "chore: record Plan 4 live verification screenshot

Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>"
```

---

## Self-review notes (author)

- **Spec coverage:** schema+RLS+storage (T1–T2), content_version+seed (T3), ContentProvider (T4), package+DTOs (T5), client factory (T6), auth/profile/uploader/content providers (T7–T10), ContentStore fallback (T11), secrets+injection (T12), sign-in+gating+sign-out (T13), verification incl. live e2e (T14). Every spec section maps to a task.
- **Offline-first:** unchanged Plan-3 SwiftData + SyncQueue path; uploader is the only swapped seam; ContentStore + bundled fallback preserve offline content.
- **Risk flagged in-plan:** exact `supabase-swift` 2.x symbol names and `Codable`-ness of `ContentBundle` must be verified against the resolved sources during implementation; each such spot says to adjust the call/encoding only, never the protocol conformance or CoastalCore.
