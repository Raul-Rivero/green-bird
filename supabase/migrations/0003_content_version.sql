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
