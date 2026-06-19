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
