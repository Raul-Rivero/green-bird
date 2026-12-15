# Coastal

An offline-first iPhone app for South Florida marine conservation volunteers.
Volunteers photograph what they find, identify it, see expert-written guidance,
and log the sighting. Reports upload when there is signal.

## What I need from you

Everything here needs your accounts, your contacts, or your decision. Items are
in the order that gets the app finished fastest.

### 1. Ask your marine expert for content (start now, likely the slowest)

The app never invents care advice, so an expert has to write or approve it.
Today it has only 4 species and 8 protocols, and those need review too.

- [ ] **Species list** for the pilot. For each one: common name, scientific
      name, category, protected status, and 2 to 4 visual traits.
- [ ] **Protocols** for each species and condition: do's, don'ts, urgency, and
      who to call.
- [ ] **These gaps first.** They currently show only general "observe from a
      distance" or "photograph and log" advice:
  - Sea turtle: stranded, entangled, dead
  - Manatee: stranded, entangled, dead
  - Coral: injured, dead
- [ ] **An animal that isn't in the list:** confirm what the app should say. It
      currently gives the FWC Wildlife Alert number (888-404-3922) and no care advice.
- [ ] **Confirm the phone number** is the right contact for every protocol.
      Coral and lionfish reports may belong with someone else.
- [ ] **Reference photos** you have the right to use, at least one per species.
      None are in the app yet.

### 2. Set up Supabase (the backend)

- [ ] Create a project at [supabase.com](https://supabase.com), or open yours if
      you already have one.
- [ ] In the **SQL Editor**, run these files one at a time, in this order:
  1. `supabase/migrations/0001_schema.sql`
  2. `supabase/migrations/0002_rls.sql`
  3. `supabase/migrations/0003_content_version.sql`
  4. `supabase/migrations/0004_security_fixes.sql`
  5. `supabase/seed/seed_content.sql`

  If you ran 1 to 3 in the past, skip them and run only 4 and 5.
  **Do not skip 4:** without it, any volunteer can make themselves an admin.
- [ ] In **Authentication**, turn off public sign-ups. Your organization creates
      the accounts.
- [ ] In **Authentication > Users**, add a test volunteer with an email and password.
- [ ] Give that volunteer a profile and one task. Replace the email, then run:

  ```sql
  insert into public.profiles (id, display_name, email, organization_name)
  select id, 'Test Volunteer', email, 'Your Organization'
  from auth.users where email = 'test@example.org';

  insert into public.volunteer_tasks
    (title, detail, due_date, location_name, kind, assigned_to_user_id)
  select 'Morning nest survey', 'Walk the dune line and log any crawls.',
         now() + interval '1 day', 'Crandon Park', 'nestSurvey', id
  from auth.users where email = 'test@example.org';
  ```

- [ ] Open `Coastal/Config/Secrets.xcconfig` and fill in the project URL and the
      **anon / publishable** key. Keep the odd-looking `https:/$()/` at the start
      of the URL: it is needed. Never use the `service_role` / secret key.

  ```
  SUPABASE_URL = https:/$()/YOUR-PROJECT.supabase.co
  SUPABASE_ANON_KEY = your-anon-key
  ```

Until the keys are filled in, the app runs on sample data and reports are never sent.

### 3. Apple and TestFlight

- [ ] An active **Apple Developer Program** membership. Tell me if it belongs to
      you or to the non-profit.
- [ ] Confirm the bundle ID `com.greenbird.Coastal` is fine. It can't be changed
      after the first upload.
- [ ] A **privacy policy** web page. The app collects names, emails, photos and
      locations.
- [ ] Sign in to your Apple account in Xcode, under Settings > Accounts.
- [ ] Names and emails of 3 to 5 pilot volunteers, and an iPhone on iOS 26 or later
      to test with.

### 4. Decisions

- [ ] **App icon:** the current one is a simple placeholder I made. Keep it or
      send me your logo.
- [ ] **Public repository:** this GitHub repo is public. Keep it that way or make
      it private?

## When you're done

Tell me once section 2 is finished. I'll then run the live tests and walk through
the whole app with the test account. Sections 1 and 3 can arrive later.

Don't paste the test password in chat. Set it in your own terminal and run the
live tests there:

```bash
cd CoastalSupabase
export SUPABASE_URL="https://YOUR-PROJECT.supabase.co"
export SUPABASE_ANON_KEY="your-anon-key"
export SUPABASE_TEST_EMAIL="test@example.org"
read -rs "SUPABASE_TEST_PASSWORD?Test password: " && export SUPABASE_TEST_PASSWORD
swift test
```

## Left for a later version

- Automatic photo identification
- A conversational Assistant
- Android

## Building the app

Requires Xcode 26 or later and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```bash
xcodegen generate
open Coastal.xcodeproj
```
