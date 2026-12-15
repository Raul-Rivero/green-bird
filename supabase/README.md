# Supabase setup (optional)

1. Create a project at [supabase.com](https://supabase.com). The free plan is enough.
2. In the **SQL Editor**, run these in order. Don't skip `0004`: without it, any
   user can make themselves an admin.
   1. `migrations/0001_schema.sql`
   2. `migrations/0002_rls.sql`
   3. `migrations/0003_content_version.sql`
   4. `migrations/0004_security_fixes.sql`
   5. `seed/seed_content.sql`
3. In **Authentication**, turn off public sign-ups, then add a test user.
4. Give that user a profile and a task (replace the email):

   ```sql
   insert into public.profiles (id, display_name, email, organization_name)
   select id, 'Test Volunteer', email, 'Demo'
   from auth.users where email = 'test@example.org';

   insert into public.volunteer_tasks
     (title, detail, due_date, location_name, kind, assigned_to_user_id)
   select 'Morning nest survey', 'Walk the dune line and log any crawls.',
          now() + interval '1 day', 'Crandon Park', 'nestSurvey', id
   from auth.users where email = 'test@example.org';
   ```

5. Put the project URL and **anon / publishable** key in
   `Coastal/Config/Secrets.xcconfig`. Keep the `https:/$()/` at the start of the
   URL. Never use the `service_role` / secret key.

To run the live tests, set `SUPABASE_URL`, `SUPABASE_ANON_KEY`,
`SUPABASE_TEST_EMAIL` and `SUPABASE_TEST_PASSWORD` in your terminal, then run
`swift test` in `CoastalSupabase`.
