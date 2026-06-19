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
