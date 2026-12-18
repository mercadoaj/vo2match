-- vo2match Phase 1: profiles + sport chips + photos metadata
-- Apply with: supabase db push  (or SQL editor)

create extension if not exists "pgcrypto";

create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  display_name text not null,
  birth_date date not null,
  gender text check (gender in ('female', 'male', 'nonbinary', 'prefer_not')),
  bio text not null default '',
  city text not null default 'Cebu City',
  sports text[] not null default '{}',
  vo2max numeric(5,1),
  race_name text,
  race_date date,
  photo_urls text[] not null default '{}',
  onboarding_complete boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint profiles_display_name_len check (char_length(display_name) between 1 and 40),
  constraint profiles_bio_len check (char_length(bio) <= 280),
  constraint profiles_photos_max check (cardinality(photo_urls) <= 5),
  constraint profiles_photos_min_when_complete check (
    not onboarding_complete or cardinality(photo_urls) >= 1
  ),
  constraint profiles_sports_min_when_complete check (
    not onboarding_complete or cardinality(sports) >= 1
  ),
  constraint profiles_age_18 check (
    birth_date <= (current_date - interval '18 years')
  )
);

create index if not exists profiles_city_idx on public.profiles (city);
create index if not exists profiles_onboarding_idx on public.profiles (onboarding_complete);
create index if not exists profiles_sports_gin on public.profiles using gin (sports);

create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists profiles_set_updated_at on public.profiles;
create trigger profiles_set_updated_at
  before update on public.profiles
  for each row execute function public.set_updated_at();

alter table public.profiles enable row level security;

drop policy if exists "Profiles are readable by authenticated users" on public.profiles;
create policy "Profiles are readable by authenticated users"
  on public.profiles for select
  to authenticated
  using (true);

drop policy if exists "Users insert own profile" on public.profiles;
create policy "Users insert own profile"
  on public.profiles for insert
  to authenticated
  with check (auth.uid() = id);

drop policy if exists "Users update own profile" on public.profiles;
create policy "Users update own profile"
  on public.profiles for update
  to authenticated
  using (auth.uid() = id)
  with check (auth.uid() = id);

drop policy if exists "Users delete own profile" on public.profiles;
create policy "Users delete own profile"
  on public.profiles for delete
  to authenticated
  using (auth.uid() = id);
