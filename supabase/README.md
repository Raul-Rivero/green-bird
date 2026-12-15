# Coastal Supabase

Apply in order against your project (SQL editor or `supabase db` CLI):

1. `migrations/0001_schema.sql`
2. `migrations/0002_rls.sql`
3. `migrations/0003_content_version.sql`
4. `migrations/0004_security_fixes.sql`
5. `seed/seed_content.sql`

Then create the Storage bucket `sighting-photos` (private) if `0002_rls.sql`
did not (it attempts `storage.create_bucket`). Create at least one volunteer
account in Auth and one row in `volunteer_tasks` assigned to it for the
end-to-end check. Set `profiles.is_admin = true` on whichever account edits
content.
