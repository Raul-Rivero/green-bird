-- Safe to run on a project that already has 0001-0003, and safe to run twice.

-- 1. Volunteers could update their whole profile row, including is_admin, and admins
--    can rewrite the safety protocols. Profiles are managed by the organization and
--    the app never writes them, so volunteers get read access only.
drop policy if exists profiles_update_own on public.profiles;
revoke insert, update, delete on public.profiles from anon, authenticated;

-- 2. content_version has no update policy, so the bump trigger silently changed nothing
--    when an admin account edited content, and phones never saw the edit. Run the
--    trigger as its owner instead.
create or replace function public.bump_content_version()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
    update public.content_version
       set version = version + 1, updated_at = now()
     where id = 1;
    return null;
end; $$;
revoke execute on function public.bump_content_version() from public, anon, authenticated;

-- 3. Limit the remaining own-row policies to signed-in users.
alter policy profiles_select_own on public.profiles to authenticated;
alter policy tasks_select_own on public.volunteer_tasks to authenticated;
alter policy sightings_insert_own on public.sightings to authenticated;
alter policy sightings_select_own on public.sightings to authenticated;
alter policy sightings_update_own on public.sightings to authenticated;
