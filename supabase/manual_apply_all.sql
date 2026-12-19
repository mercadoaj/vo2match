-- vo2match: apply all schema + 50 Cebu seed athletes (incl. matched demos) in one paste
-- Paste into Supabase Dashboard → SQL Editor → Run
-- Safe to re-run where migrations use IF NOT EXISTS / ON CONFLICT
-- Generated from supabase/migrations/*.sql — do not edit by hand; prefer source migrations

begin;

-- ========== 20241218000001_profiles.sql ==========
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
  show_me text not null default 'everyone',
  onboarding_complete boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint profiles_display_name_len check (char_length(display_name) between 1 and 40),
  constraint profiles_bio_len check (char_length(bio) <= 280),
  constraint profiles_photos_max check (cardinality(photo_urls) <= 5),
  -- Photos optional at onboarding complete (MVP); see 20241218000005_optional_onboarding_photos.sql
  constraint profiles_sports_min_when_complete check (
    not onboarding_complete or cardinality(sports) >= 1
  ),
  constraint profiles_age_18 check (
    birth_date <= (current_date - interval '18 years')
  ),
  constraint profiles_show_me_check check (show_me in ('everyone', 'women', 'men'))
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

-- ========== 20241218000002_swipes.sql ==========
-- vo2match Phase 2: like / pass writes (mutual match prep for Phase 3)

create table if not exists public.swipes (
  id uuid primary key default gen_random_uuid(),
  swiper_id uuid not null references public.profiles (id) on delete cascade,
  target_id uuid not null references public.profiles (id) on delete cascade,
  direction text not null check (direction in ('like', 'pass')),
  created_at timestamptz not null default now(),
  constraint swipes_no_self check (swiper_id <> target_id),
  constraint swipes_unique_pair unique (swiper_id, target_id)
);

create index if not exists swipes_swiper_idx on public.swipes (swiper_id);
create index if not exists swipes_target_idx on public.swipes (target_id);
create index if not exists swipes_likes_idx on public.swipes (target_id, direction)
  where direction = 'like';

alter table public.swipes enable row level security;

drop policy if exists "Users read own swipes" on public.swipes;
create policy "Users read own swipes"
  on public.swipes for select
  to authenticated
  using (auth.uid() = swiper_id or auth.uid() = target_id);

drop policy if exists "Users insert own swipes" on public.swipes;
create policy "Users insert own swipes"
  on public.swipes for insert
  to authenticated
  with check (auth.uid() = swiper_id);

drop policy if exists "Users delete own swipes" on public.swipes;
create policy "Users delete own swipes"
  on public.swipes for delete
  to authenticated
  using (auth.uid() = swiper_id);

-- Matches table stub for Phase 3 (created early so seed / mutual likes can land)
create table if not exists public.matches (
  id uuid primary key default gen_random_uuid(),
  user_a uuid not null references public.profiles (id) on delete cascade,
  user_b uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  constraint matches_ordered check (user_a < user_b),
  constraint matches_unique unique (user_a, user_b)
);

alter table public.matches enable row level security;

drop policy if exists "Participants read matches" on public.matches;
create policy "Participants read matches"
  on public.matches for select
  to authenticated
  using (auth.uid() = user_a or auth.uid() = user_b);

create or replace function public.maybe_create_match()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  a uuid;
  b uuid;
begin
  if new.direction <> 'like' then
    return new;
  end if;

  if exists (
    select 1 from public.swipes s
    where s.swiper_id = new.target_id
      and s.target_id = new.swiper_id
      and s.direction = 'like'
  ) then
    a := least(new.swiper_id, new.target_id);
    b := greatest(new.swiper_id, new.target_id);
    insert into public.matches (user_a, user_b)
    values (a, b)
    on conflict (user_a, user_b) do nothing;
  end if;

  return new;
end;
$$;

drop trigger if exists swipes_maybe_match on public.swipes;
create trigger swipes_maybe_match
  after insert on public.swipes
  for each row execute function public.maybe_create_match();

-- ========== 20241218000003_storage.sql ==========
-- Profile photos bucket (max 5 tracked on profiles.photo_urls)

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'profile-photos',
  'profile-photos',
  true,
  5242880, -- 5 MiB
  array['image/jpeg', 'image/png', 'image/webp', 'image/heic']
)
on conflict (id) do update set
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

-- Path convention: {user_id}/{uuid}.jpg
drop policy if exists "Public read profile photos" on storage.objects;
create policy "Public read profile photos"
  on storage.objects for select
  to public
  using (bucket_id = 'profile-photos');

drop policy if exists "Users upload own profile photos" on storage.objects;
create policy "Users upload own profile photos"
  on storage.objects for insert
  to authenticated
  with check (
    bucket_id = 'profile-photos'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "Users update own profile photos" on storage.objects;
create policy "Users update own profile photos"
  on storage.objects for update
  to authenticated
  using (
    bucket_id = 'profile-photos'
    and (storage.foldername(name))[1] = auth.uid()::text
  )
  with check (
    bucket_id = 'profile-photos'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "Users delete own profile photos" on storage.objects;
create policy "Users delete own profile photos"
  on storage.objects for delete
  to authenticated
  using (
    bucket_id = 'profile-photos'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

-- ========== 20241218000004_seed_cebu_athletes.sql ==========
-- Seed: 20 Cebu City athletes (10 female / 10 male) for Discover deck.
-- Creates auth.users stubs + profiles. Safe to re-run (upserts by id).

create or replace function public._seed_athlete(
  p_id uuid,
  p_phone text,
  p_name text,
  p_birth date,
  p_gender text,
  p_bio text,
  p_sports text[],
  p_vo2max numeric,
  p_race_name text,
  p_race_date date,
  p_photo text
) returns void
language plpgsql
security definer
set search_path = public, auth
as $$
begin
  insert into auth.users (
    instance_id,
    id,
    aud,
    role,
    phone,
    phone_confirmed_at,
    raw_app_meta_data,
    raw_user_meta_data,
    created_at,
    updated_at,
    is_sso_user,
    is_anonymous
  ) values (
    '00000000-0000-0000-0000-000000000000',
    p_id,
    'authenticated',
    'authenticated',
    p_phone,
    now(),
    '{"provider":"phone","providers":["phone"]}'::jsonb,
    jsonb_build_object('display_name', p_name),
    now(),
    now(),
    false,
    false
  )
  on conflict (id) do nothing;

  insert into public.profiles (
    id, display_name, birth_date, gender, bio, city, sports,
    vo2max, race_name, race_date, photo_urls, onboarding_complete
  ) values (
    p_id, p_name, p_birth, p_gender, p_bio, 'Cebu City', p_sports,
    p_vo2max, p_race_name, p_race_date, array[p_photo], true
  )
  on conflict (id) do update set
    display_name = excluded.display_name,
    birth_date = excluded.birth_date,
    gender = excluded.gender,
    bio = excluded.bio,
    city = excluded.city,
    sports = excluded.sports,
    vo2max = excluded.vo2max,
    race_name = excluded.race_name,
    race_date = excluded.race_date,
    photo_urls = excluded.photo_urls,
    onboarding_complete = true,
    updated_at = now();
end;
$$;

-- Female athletes (10)
select public._seed_athlete(
  'a1000000-0000-4000-8000-000000000001'::uuid, '+639170000001',
  'Alya Santos', '1998-03-12', 'female',
  'Sunrise runs along SRP. Looking for long-run buddies.',
  array['Running','Trail Running','Yoga'], 48.0, 'Cebu Marathon', '2026-03-15',
  'https://images.unsplash.com/photo-1594381898411-846e7d193883?w=800'
);
select public._seed_athlete(
  'a1000000-0000-4000-8000-000000000002'::uuid, '+639170000002',
  'Bea Lim', '1996-07-22', 'female',
  'Hyrox + strength. Coffee after sessions non-negotiable.',
  array['Hyrox','Strength Training','CrossFit'], 42.5, 'Cebu Hyrox', '2026-05-10',
  'https://images.unsplash.com/photo-1606902965551-dce093cda6e7?w=800'
);
select public._seed_athlete(
  'a1000000-0000-4000-8000-000000000003'::uuid, '+639170000003',
  'Carla Reyes', '2001-01-08', 'female',
  'Swim squad mornings, bike weekends. Ironman curious.',
  array['Swimming','Cycling','Triathlon'], 51.2, 'Cobra Ironman 70.3', '2026-08-02',
  'https://images.unsplash.com/photo-1548690312-e3b507d8c110?w=800'
);
select public._seed_athlete(
  'a1000000-0000-4000-8000-000000000004'::uuid, '+639170000004',
  'Dina Cruz', '1994-11-30', 'female',
  'Climbing gym regular. Also hike Osmeña Peak.',
  array['Climbing','Hiking','Yoga'], null, null, null,
  'https://images.unsplash.com/photo-1518611012118-696072aa579a?w=800'
);
select public._seed_athlete(
  'a1000000-0000-4000-8000-000000000005'::uuid, '+639170000005',
  'Elena Tan', '1999-05-19', 'female',
  'Boxing pads + mobility. Prefer early sessions.',
  array['Boxing','Mobility','Running'], 39.0, null, null,
  'https://images.unsplash.com/photo-1571019613454-1cb2f99b2d8b?w=800'
);
select public._seed_athlete(
  'a1000000-0000-4000-8000-000000000006'::uuid, '+639170000006',
  'Faith Ong', '1997-09-03', 'female',
  'Pickleball addict. Looking for doubles partners in Cebu.',
  array['Pickleball','Tennis','Badminton'], null, 'Cebu Open Doubles', '2026-04-20',
  'https://images.unsplash.com/photo-1518310383802-640c2de311b2?w=800'
);
select public._seed_athlete(
  'a1000000-0000-4000-8000-000000000007'::uuid, '+639170000007',
  'Gia Navarro', '2000-02-14', 'female',
  'Muay Thai 4x/week. Also weekend trail runs.',
  array['Muay Thai','Trail Running','Strength Training'], 44.0, null, null,
  'https://images.unsplash.com/photo-1541625602330-2277a4c46182?w=800'
);
select public._seed_athlete(
  'a1000000-0000-4000-8000-000000000008'::uuid, '+639170000008',
  'Hera Villanueva', '1995-06-27', 'female',
  'Road cycling IT Park loops. Paceline welcome.',
  array['Cycling','Running','Swimming'], 46.8, 'Tour de Cebu', '2026-06-14',
  'https://images.unsplash.com/photo-1434682881908-b43d0467b798?w=800'
);
select public._seed_athlete(
  'a1000000-0000-4000-8000-000000000009'::uuid, '+639170000009',
  'Isla Mendoza', '1998-12-01', 'female',
  'Dance fitness + pilates. Sunshine sessions preferred.',
  array['Dance','Pilates','Yoga'], null, null, null,
  'https://images.unsplash.com/photo-1529626455594-4ff0802cfb7e?w=800'
);
select public._seed_athlete(
  'a1000000-0000-4000-8000-000000000010'::uuid, '+639170000010',
  'Jade Flores', '1993-04-17', 'female',
  'Ultra training for Mt. Manunggal. Soft surfaces only.',
  array['Trail Running','Hiking','Ultrarunning'], 52.0, 'Manunggal Ultra', '2026-09-12',
  'https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=800'
);

-- Male athletes (10)
select public._seed_athlete(
  'a1000000-0000-4000-8000-000000000011'::uuid, '+639170000011',
  'Ken Abad', '1996-08-09', 'male',
  '5K speedwork + gym. Looking for pacing partners.',
  array['Running','Strength Training','Basketball'], 55.0, 'Cebu Marathon', '2026-03-15',
  'https://images.unsplash.com/photo-1579758629938-03607ccdbaba?w=800'
);
select public._seed_athlete(
  'a1000000-0000-4000-8000-000000000012'::uuid, '+639170000012',
  'Leo Garcia', '1992-10-21', 'male',
  'Triathlete. Ocean swims at Shang. Bike Saturdays.',
  array['Triathlon','Swimming','Cycling'], 58.4, 'Cobra Ironman 70.3', '2026-08-02',
  'https://images.unsplash.com/photo-1594737625785-a6cbdabd333c?w=800'
);
select public._seed_athlete(
  'a1000000-0000-4000-8000-000000000013'::uuid, '+639170000013',
  'Marco Sy', '1999-03-05', 'male',
  'Bouldering + calisthenics. Ayala gym evenings.',
  array['Climbing','Calisthenics','Mobility'], null, null, null,
  'https://images.unsplash.com/photo-1605296867304-46d5465a13f1?w=800'
);
select public._seed_athlete(
  'a1000000-0000-4000-8000-000000000014'::uuid, '+639170000014',
  'Nico Ramos', '1997-01-28', 'male',
  'Football Sundays, futsal midweek. Midfielder.',
  array['Football','Futsal','Running'], 47.0, null, null,
  'https://images.unsplash.com/photo-1567013127542-490d757e51fc?w=800'
);
select public._seed_athlete(
  'a1000000-0000-4000-8000-000000000015'::uuid, '+639170000015',
  'Owen Dy', '1994-07-11', 'male',
  'Hyrox + CrossFit. Race day nerves welcome.',
  array['Hyrox','CrossFit','Strength Training'], 50.5, 'Cebu Hyrox', '2026-05-10',
  'https://images.unsplash.com/photo-1581009146145-b5ef050c2e1e?w=800'
);
select public._seed_athlete(
  'a1000000-0000-4000-8000-000000000016'::uuid, '+639170000016',
  'Paulo Chua', '2000-09-16', 'male',
  'Surfing when swell hits. Also skate park sessions.',
  array['Surfing','Skateboarding','Swimming'], null, null, null,
  'https://images.unsplash.com/photo-1549476464-37392f717541?w=800'
);
select public._seed_athlete(
  'a1000000-0000-4000-8000-000000000017'::uuid, '+639170000017',
  'Quinn Torres', '1995-12-24', 'male',
  'Road bike + espresso. Looking for group rides.',
  array['Cycling','Running','Hiking'], 49.0, 'Tour de Cebu', '2026-06-14',
  'https://images.unsplash.com/photo-1611672585731-fa10603fb9e0?w=800'
);
select public._seed_athlete(
  'a1000000-0000-4000-8000-000000000018'::uuid, '+639170000018',
  'Rafael Go', '1998-05-02', 'male',
  'Boxing sparring + jump rope. Respect the craft.',
  array['Boxing','Muay Thai','Strength Training'], 45.5, null, null,
  'https://images.unsplash.com/photo-1556817411-31ae72fa3ea0?w=800'
);
select public._seed_athlete(
  'a1000000-0000-4000-8000-000000000019'::uuid, '+639170000019',
  'Sam Uy', '1991-11-07', 'male',
  'Masters swimming + open water. Slow twitches welcome.',
  array['Swimming','Triathlon','Yoga'], 53.0, null, null,
  'https://images.unsplash.com/photo-1599058917212-d750089bc07e?w=800'
);
select public._seed_athlete(
  'a1000000-0000-4000-8000-000000000020'::uuid, '+639170000020',
  'Tyler Yap', '1996-02-18', 'male',
  'Basketball + pickup runs. Looking for consistent crew.',
  array['Basketball','Running','Weightlifting'], null, null, null,
  'https://images.unsplash.com/photo-1597452485669-2c7bb5fef90d?w=800'
);

drop function if exists public._seed_athlete(
  uuid, text, text, date, text, text, text[], numeric, text, date, text
);

-- ========== 20241218000005_optional_onboarding_photos.sql ==========
-- MVP: allow completing onboarding without photos (Storage / picker may fail on device).
alter table public.profiles
  drop constraint if exists profiles_photos_min_when_complete;

-- ========== 20241218000006_show_me_preference.sql ==========
alter table public.profiles
  add column if not exists show_me text not null default 'everyone';

alter table public.profiles
  drop constraint if exists profiles_show_me_check;

alter table public.profiles
  add constraint profiles_show_me_check
  check (show_me in ('everyone', 'women', 'men'));

-- ========== 20241218000007_swipes_delete_own.sql ==========
drop policy if exists "Users delete own swipes" on public.swipes;
create policy "Users delete own swipes"
  on public.swipes for delete
  to authenticated
  using (auth.uid() = swiper_id);

-- ========== 20241218000008_match_update_realtime.sql ==========
create or replace function public.maybe_create_match()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  a uuid;
  b uuid;
begin
  if new.direction <> 'like' then
    return new;
  end if;

  if exists (
    select 1 from public.swipes s
    where s.swiper_id = new.target_id
      and s.target_id = new.swiper_id
      and s.direction = 'like'
  ) then
    a := least(new.swiper_id, new.target_id);
    b := greatest(new.swiper_id, new.target_id);
    insert into public.matches (user_a, user_b)
    values (a, b)
    on conflict (user_a, user_b) do nothing;
  end if;

  return new;
end;
$$;

drop trigger if exists swipes_maybe_match_update on public.swipes;
create trigger swipes_maybe_match_update
  after update of direction on public.swipes
  for each row
  when (new.direction = 'like' and old.direction is distinct from new.direction)
  execute function public.maybe_create_match();

do $$
begin
  begin
    alter publication supabase_realtime add table public.matches;
  exception
    when duplicate_object then null;
    when undefined_object then null;
  end;
end;
$$;

-- ========== 20241218000009_messages_chat.sql ==========
create table if not exists public.messages (
  id uuid primary key default gen_random_uuid(),
  match_id uuid not null references public.matches (id) on delete cascade,
  sender_id uuid not null references public.profiles (id) on delete cascade,
  body text not null,
  created_at timestamptz not null default now(),
  constraint messages_body_len check (
    char_length(btrim(body)) between 1 and 2000
  )
);

create index if not exists messages_match_created_idx
  on public.messages (match_id, created_at);

create index if not exists messages_sender_idx
  on public.messages (sender_id);

create table if not exists public.match_reads (
  match_id uuid not null references public.matches (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  last_read_at timestamptz not null default now(),
  primary key (match_id, user_id)
);

create index if not exists match_reads_user_idx
  on public.match_reads (user_id);

create or replace function public.messages_sender_is_participant()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if not exists (
    select 1
    from public.matches m
    where m.id = new.match_id
      and (m.user_a = new.sender_id or m.user_b = new.sender_id)
  ) then
    raise exception 'sender is not a match participant';
  end if;
  return new;
end;
$$;

drop trigger if exists messages_check_participant on public.messages;
create trigger messages_check_participant
  before insert on public.messages
  for each row execute function public.messages_sender_is_participant();

alter table public.messages enable row level security;
alter table public.match_reads enable row level security;

drop policy if exists "Participants read messages" on public.messages;
create policy "Participants read messages"
  on public.messages for select
  to authenticated
  using (
    exists (
      select 1 from public.matches m
      where m.id = match_id
        and (m.user_a = auth.uid() or m.user_b = auth.uid())
    )
  );

drop policy if exists "Participants insert messages" on public.messages;
create policy "Participants insert messages"
  on public.messages for insert
  to authenticated
  with check (
    auth.uid() = sender_id
    and exists (
      select 1 from public.matches m
      where m.id = match_id
        and (m.user_a = auth.uid() or m.user_b = auth.uid())
    )
  );

drop policy if exists "Users read own match_reads" on public.match_reads;
create policy "Users read own match_reads"
  on public.match_reads for select
  to authenticated
  using (auth.uid() = user_id);

drop policy if exists "Users upsert own match_reads" on public.match_reads;
create policy "Users upsert own match_reads"
  on public.match_reads for insert
  to authenticated
  with check (
    auth.uid() = user_id
    and exists (
      select 1 from public.matches m
      where m.id = match_id
        and (m.user_a = auth.uid() or m.user_b = auth.uid())
    )
  );

drop policy if exists "Users update own match_reads" on public.match_reads;
create policy "Users update own match_reads"
  on public.match_reads for update
  to authenticated
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

do $$
begin
  begin
    alter publication supabase_realtime add table public.messages;
  exception
    when duplicate_object then null;
    when undefined_object then null;
  end;
end;
$$;

-- ========== 20241218000010_blocks_reports.sql ==========
-- Phase 5: block + report (safety) — exclude blocked from deck / chat.

create table if not exists public.blocks (
  id uuid primary key default gen_random_uuid(),
  blocker_id uuid not null references public.profiles (id) on delete cascade,
  blocked_id uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  constraint blocks_no_self check (blocker_id <> blocked_id),
  constraint blocks_unique_pair unique (blocker_id, blocked_id)
);

create index if not exists blocks_blocker_idx on public.blocks (blocker_id);
create index if not exists blocks_blocked_idx on public.blocks (blocked_id);

create table if not exists public.reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid not null references public.profiles (id) on delete cascade,
  reported_id uuid not null references public.profiles (id) on delete cascade,
  reason text not null,
  details text not null default '',
  created_at timestamptz not null default now(),
  constraint reports_no_self check (reporter_id <> reported_id),
  constraint reports_reason_len check (char_length(btrim(reason)) between 1 and 80),
  constraint reports_details_len check (char_length(details) <= 500)
);

create index if not exists reports_reporter_idx on public.reports (reporter_id);
create index if not exists reports_reported_idx on public.reports (reported_id);
create index if not exists reports_created_idx on public.reports (created_at desc);

alter table public.blocks enable row level security;
alter table public.reports enable row level security;

drop policy if exists "Users read related blocks" on public.blocks;
create policy "Users read related blocks"
  on public.blocks for select
  to authenticated
  using (auth.uid() = blocker_id or auth.uid() = blocked_id);

drop policy if exists "Users insert own blocks" on public.blocks;
create policy "Users insert own blocks"
  on public.blocks for insert
  to authenticated
  with check (auth.uid() = blocker_id);

drop policy if exists "Users delete own blocks" on public.blocks;
create policy "Users delete own blocks"
  on public.blocks for delete
  to authenticated
  using (auth.uid() = blocker_id);

drop policy if exists "Users read own reports" on public.reports;
create policy "Users read own reports"
  on public.reports for select
  to authenticated
  using (auth.uid() = reporter_id);

drop policy if exists "Users insert own reports" on public.reports;
create policy "Users insert own reports"
  on public.reports for insert
  to authenticated
  with check (auth.uid() = reporter_id);

create or replace function public.is_blocked_pair(a uuid, b uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.blocks
    where (blocker_id = a and blocked_id = b)
       or (blocker_id = b and blocked_id = a)
  );
$$;

revoke all on function public.is_blocked_pair(uuid, uuid) from public;
grant execute on function public.is_blocked_pair(uuid, uuid) to authenticated;

create or replace function public.messages_sender_is_participant()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  other_id uuid;
begin
  select case
    when m.user_a = new.sender_id then m.user_b
    when m.user_b = new.sender_id then m.user_a
    else null
  end
  into other_id
  from public.matches m
  where m.id = new.match_id;

  if other_id is null then
    raise exception 'sender is not a match participant';
  end if;

  if public.is_blocked_pair(new.sender_id, other_id) then
    raise exception 'messaging blocked between these users';
  end if;

  return new;
end;
$$;

drop trigger if exists messages_check_participant on public.messages;
create trigger messages_check_participant
  before insert on public.messages
  for each row execute function public.messages_sender_is_participant();

-- ========== 20241219000011_looking_for_easy_pace.sql ==========
-- Stitch profile fields: VO2max stays; add easy pace + looking-for (no Telemetry).

alter table public.profiles
  add column if not exists easy_pace text;

alter table public.profiles
  add column if not exists looking_for text;

alter table public.profiles
  drop constraint if exists profiles_easy_pace_len;
alter table public.profiles
  add constraint profiles_easy_pace_len check (
    easy_pace is null or char_length(btrim(easy_pace)) between 1 and 40
  );

alter table public.profiles
  drop constraint if exists profiles_looking_for_check;
alter table public.profiles
  add constraint profiles_looking_for_check check (
    looking_for is null
    or looking_for in ('Training Partner', 'Race Prep', 'Pace Buddy')
  );

-- ========== 20241219000012_seed_cebu_athletes_40.sql ==========
-- Expand Cebu seed to 40 athletes (20 female / 20 male) + looking_for / easy_pace.

create or replace function public._seed_athlete(
  p_id uuid,
  p_phone text,
  p_name text,
  p_birth date,
  p_gender text,
  p_bio text,
  p_sports text[],
  p_vo2max numeric,
  p_race_name text,
  p_race_date date,
  p_photo text,
  p_looking_for text default null,
  p_easy_pace text default null
) returns void
language plpgsql
security definer
set search_path = public, auth
as $$
begin
  insert into auth.users (
    instance_id, id, aud, role, phone, phone_confirmed_at,
    raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
    is_sso_user, is_anonymous
  ) values (
    '00000000-0000-0000-0000-000000000000',
    p_id, 'authenticated', 'authenticated', p_phone, now(),
    '{"provider":"phone","providers":["phone"]}'::jsonb,
    jsonb_build_object('display_name', p_name),
    now(), now(), false, false
  )
  on conflict (id) do nothing;

  insert into public.profiles (
    id, display_name, birth_date, gender, bio, city, sports,
    vo2max, race_name, race_date, photo_urls, looking_for, easy_pace,
    onboarding_complete
  ) values (
    p_id, p_name, p_birth, p_gender, p_bio, 'Cebu City', p_sports,
    p_vo2max, p_race_name, p_race_date, array[p_photo],
    p_looking_for, p_easy_pace, true
  )
  on conflict (id) do update set
    display_name = excluded.display_name,
    birth_date = excluded.birth_date,
    gender = excluded.gender,
    bio = excluded.bio,
    city = excluded.city,
    sports = excluded.sports,
    vo2max = excluded.vo2max,
    race_name = excluded.race_name,
    race_date = excluded.race_date,
    photo_urls = excluded.photo_urls,
    looking_for = excluded.looking_for,
    easy_pace = excluded.easy_pace,
    onboarding_complete = true,
    updated_at = now();
end;
$$;

-- Refresh looking_for / easy_pace on original 20
select public._seed_athlete('a1000000-0000-4000-8000-000000000001'::uuid,'+639170000001','Alya Santos','1998-03-12','female','Sunrise runs along SRP. Looking for long-run buddies.',array['Running','Trail Running','Yoga'],48.0,'Cebu Marathon','2026-03-15','https://images.unsplash.com/photo-1594381898411-846e7d193883?w=800','Pace Buddy','5:20 /km');
select public._seed_athlete('a1000000-0000-4000-8000-000000000002'::uuid,'+639170000002','Bea Lim','1996-07-22','female','Hyrox + strength. Coffee after sessions non-negotiable.',array['Hyrox','Strength Training','CrossFit'],42.5,'Cebu Hyrox','2026-05-10','https://images.unsplash.com/photo-1606902965551-dce093cda6e7?w=800','Race Prep',null);
select public._seed_athlete('a1000000-0000-4000-8000-000000000003'::uuid,'+639170000003','Carla Reyes','2001-01-08','female','Swim squad mornings, bike weekends. Ironman curious.',array['Swimming','Cycling','Triathlon'],51.2,'Cobra Ironman 70.3','2026-08-02','https://images.unsplash.com/photo-1548690312-e3b507d8c110?w=800','Race Prep','1:40 /100m');
select public._seed_athlete('a1000000-0000-4000-8000-000000000004'::uuid,'+639170000004','Dina Cruz','1994-11-30','female','Climbing gym regular. Also hike Osmeña Peak.',array['Climbing','Hiking','Yoga'],null,null,null,'https://images.unsplash.com/photo-1518611012118-696072aa579a?w=800','Training Partner',null);
select public._seed_athlete('a1000000-0000-4000-8000-000000000005'::uuid,'+639170000005','Elena Tan','1999-05-19','female','Boxing pads + mobility. Prefer early sessions.',array['Boxing','Mobility','Running'],39.0,null,null,'https://images.unsplash.com/photo-1571019613454-1cb2f99b2d8b?w=800','Training Partner',null);
select public._seed_athlete('a1000000-0000-4000-8000-000000000006'::uuid,'+639170000006','Faith Ong','1997-09-03','female','Pickleball addict. Looking for doubles partners in Cebu.',array['Pickleball','Tennis','Badminton'],null,'Cebu Open Doubles','2026-04-20','https://images.unsplash.com/photo-1518310383802-640c2de311b2?w=800','Training Partner',null);
select public._seed_athlete('a1000000-0000-4000-8000-000000000007'::uuid,'+639170000007','Gia Navarro','2000-02-14','female','Muay Thai 4x/week. Also weekend trail runs.',array['Muay Thai','Trail Running','Strength Training'],44.0,null,null,'https://images.unsplash.com/photo-1541625602330-2277a4c46182?w=800','Pace Buddy','5:45 /km');
select public._seed_athlete('a1000000-0000-4000-8000-000000000008'::uuid,'+639170000008','Hera Villanueva','1995-06-27','female','Road cycling IT Park loops. Paceline welcome.',array['Cycling','Running','Swimming'],46.8,'Tour de Cebu','2026-06-14','https://images.unsplash.com/photo-1434682881908-b43d0467b798?w=800','Race Prep','5:15 /km');
select public._seed_athlete('a1000000-0000-4000-8000-000000000009'::uuid,'+639170000009','Isla Mendoza','1998-12-01','female','Dance fitness + pilates. Sunshine sessions preferred.',array['Dance','Pilates','Yoga'],null,null,null,'https://images.unsplash.com/photo-1529626455594-4ff0802cfb7e?w=800','Training Partner',null);
select public._seed_athlete('a1000000-0000-4000-8000-000000000010'::uuid,'+639170000010','Jade Flores','1993-04-17','female','Ultra training for Mt. Manunggal. Soft surfaces only.',array['Trail Running','Hiking','Ultrarunning'],52.0,'Manunggal Ultra','2026-09-12','https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=800','Race Prep','6:10 /km');
select public._seed_athlete('a1000000-0000-4000-8000-000000000011'::uuid,'+639170000011','Ken Abad','1996-08-09','male','5K speedwork + gym. Looking for pacing partners.',array['Running','Strength Training','Basketball'],55.0,'Cebu Marathon','2026-03-15','https://images.unsplash.com/photo-1579758629938-03607ccdbaba?w=800','Pace Buddy','4:50 /km');
select public._seed_athlete('a1000000-0000-4000-8000-000000000012'::uuid,'+639170000012','Leo Garcia','1992-10-21','male','Triathlete. Ocean swims at Shang. Bike Saturdays.',array['Triathlon','Swimming','Cycling'],58.4,'Cobra Ironman 70.3','2026-08-02','https://images.unsplash.com/photo-1594737625785-a6cbdabd333c?w=800','Race Prep','4:45 /km');
select public._seed_athlete('a1000000-0000-4000-8000-000000000013'::uuid,'+639170000013','Marco Sy','1999-03-05','male','Bouldering + calisthenics. Ayala gym evenings.',array['Climbing','Calisthenics','Mobility'],null,null,null,'https://images.unsplash.com/photo-1605296867304-46d5465a13f1?w=800','Training Partner',null);
select public._seed_athlete('a1000000-0000-4000-8000-000000000014'::uuid,'+639170000014','Nico Ramos','1997-01-28','male','Football Sundays, futsal midweek. Midfielder.',array['Football','Futsal','Running'],47.0,null,null,'https://images.unsplash.com/photo-1567013127542-490d757e51fc?w=800','Training Partner','5:30 /km');
select public._seed_athlete('a1000000-0000-4000-8000-000000000015'::uuid,'+639170000015','Owen Dy','1994-07-11','male','Hyrox + CrossFit. Race day nerves welcome.',array['Hyrox','CrossFit','Strength Training'],50.5,'Cebu Hyrox','2026-05-10','https://images.unsplash.com/photo-1581009146145-b5ef050c2e1e?w=800','Race Prep',null);
select public._seed_athlete('a1000000-0000-4000-8000-000000000016'::uuid,'+639170000016','Paulo Chua','2000-09-16','male','Surfing when swell hits. Also skate park sessions.',array['Surfing','Skateboarding','Swimming'],null,null,null,'https://images.unsplash.com/photo-1549476464-37392f717541?w=800','Training Partner',null);
select public._seed_athlete('a1000000-0000-4000-8000-000000000017'::uuid,'+639170000017','Quinn Torres','1995-12-24','male','Road bike + espresso. Looking for group rides.',array['Cycling','Running','Hiking'],49.0,'Tour de Cebu','2026-06-14','https://images.unsplash.com/photo-1611672585731-fa10603fb9e0?w=800','Race Prep','5:00 /km');
select public._seed_athlete('a1000000-0000-4000-8000-000000000018'::uuid,'+639170000018','Rafael Go','1998-05-02','male','Boxing sparring + jump rope. Respect the craft.',array['Boxing','Muay Thai','Strength Training'],45.5,null,null,'https://images.unsplash.com/photo-1556817411-31ae72fa3ea0?w=800','Training Partner',null);
select public._seed_athlete('a1000000-0000-4000-8000-000000000019'::uuid,'+639170000019','Sam Uy','1991-11-07','male','Masters swimming + open water. Slow twitches welcome.',array['Swimming','Triathlon','Yoga'],53.0,null,null,'https://images.unsplash.com/photo-1599058917212-d750089bc07e?w=800','Pace Buddy','1:35 /100m');
select public._seed_athlete('a1000000-0000-4000-8000-000000000020'::uuid,'+639170000020','Tyler Yap','1996-02-18','male','Basketball + pickup runs. Looking for consistent crew.',array['Basketball','Running','Weightlifting'],null,null,null,'https://images.unsplash.com/photo-1597452485669-2c7bb5fef90d?w=800','Training Partner',null);

-- New female 021–030
select public._seed_athlete('a1000000-0000-4000-8000-000000000021'::uuid,'+639170000021','Una Beltran','1997-04-11','female','Gravel loops around Cordova. Looking for paceline partners.',array['Gravel Cycling','Road Cycling','Strength'],51.0,'Cebu Gran Fondo','2026-07-18','https://images.unsplash.com/photo-1524504388940-b1c1722653e1?w=800','Race Prep','5:40 /km');
select public._seed_athlete('a1000000-0000-4000-8000-000000000022'::uuid,'+639170000022','Vera Quijano','1999-08-25','female','Open-water mornings at Shangri-La Mactan.',array['Open Water','Swimming','Triathlon'],49.5,'Cobra Ironman 70.3','2026-08-02','https://images.unsplash.com/photo-1488426862026-3ee34a7d66df?w=800','Training Partner','1:45 /100m');
select public._seed_athlete('a1000000-0000-4000-8000-000000000023'::uuid,'+639170000023','Willa Kho','1995-02-03','female','Road running SRP tempo. Need a 5K buddy.',array['Road Running','Running','Mobility'],46.0,'Cebu Marathon','2026-03-15','https://images.unsplash.com/photo-1544005313-94ddf0286df2?w=800','Pace Buddy','5:10 /km');
select public._seed_athlete('a1000000-0000-4000-8000-000000000024'::uuid,'+639170000024','Xena Padua','2000-06-19','female','Pickleball / padel after work in IT Park.',array['Pickleball / Padel','Tennis','Badminton'],null,null,null,'https://images.unsplash.com/photo-1531746020798-e6953c6e8e04?w=800','Training Partner',null);
select public._seed_athlete('a1000000-0000-4000-8000-000000000025'::uuid,'+639170000025','Yana Sison','1994-12-08','female','Boxing / Muay Thai 5x week. Pads welcome.',array['Boxing / Muay Thai','Strength','Mobility'],41.5,null,null,'https://images.unsplash.com/photo-1580489944761-15a19d654956?w=800','Training Partner',null);
select public._seed_athlete('a1000000-0000-4000-8000-000000000026'::uuid,'+639170000026','Zia Montemayor','1998-01-22','female','Hyrox + road cycling weekends.',array['Hyrox','Road Cycling','Strength Training'],47.2,'Cebu Hyrox','2026-05-10','https://images.unsplash.com/photo-1438761681033-6461ffad8d80?w=800','Race Prep','5:30 /km');
select public._seed_athlete('a1000000-0000-4000-8000-000000000027'::uuid,'+639170000027','Aira Delos Santos','1996-09-14','female','Trail runs up Osmeña Peak. Soft surfaces.',array['Trail Running','Hiking','Ultrarunning'],50.0,'Manunggal Ultra','2026-09-12','https://images.unsplash.com/photo-1548142813-c348350df52b?w=800','Race Prep','6:00 /km');
select public._seed_athlete('a1000000-0000-4000-8000-000000000028'::uuid,'+639170000028','Bianca Yu','2001-03-30','female','Yoga + pilates recovery. Occasional 10K.',array['Yoga','Pilates','Road Running'],38.0,null,null,'https://images.unsplash.com/photo-1531123897727-8f129e1688ce?w=800','Pace Buddy','6:20 /km');
select public._seed_athlete('a1000000-0000-4000-8000-000000000029'::uuid,'+639170000029','Celine Go','1993-07-07','female','Strength + basketball pickup at Ayala.',array['Strength','Basketball','Running'],44.0,null,null,'https://images.unsplash.com/photo-1554151228-14d9def656e4?w=800','Training Partner',null);
select public._seed_athlete('a1000000-0000-4000-8000-000000000030'::uuid,'+639170000030','Dana Figueroa','1997-11-16','female','Triathlon brick sessions. Looking for bike pack.',array['Triathlon','Swimming','Road Cycling'],54.0,'Cobra Ironman 70.3','2026-08-02','https://images.unsplash.com/photo-1508214751196-bcfd4ca60f91?w=800','Race Prep','5:05 /km');

-- New male 031–040
select public._seed_athlete('a1000000-0000-4000-8000-000000000031'::uuid,'+639170000031','Uriel Banaybanay','1995-05-21','male','Gravel + espresso. Paceline Saturdays.',array['Gravel Cycling','Road Cycling','Hiking'],52.5,'Tour de Cebu','2026-06-14','https://images.unsplash.com/photo-1530549387789-4c1017266635?w=800','Race Prep','4:55 /km');
select public._seed_athlete('a1000000-0000-4000-8000-000000000032'::uuid,'+639170000032','Vince Alcantara','1998-10-02','male','Open water + masters swim.',array['Open Water','Swimming','Triathlon'],56.0,null,null,'https://images.unsplash.com/photo-1571019614242-c5c5dee9f50b?w=800','Training Partner','1:30 /100m');
select public._seed_athlete('a1000000-0000-4000-8000-000000000033'::uuid,'+639170000033','Wade Co','1994-01-18','male','Road running tempos. Need a marathon pacer.',array['Road Running','Running','Strength Training'],57.0,'Cebu Marathon','2026-03-15','https://images.unsplash.com/photo-1517838277536-f5f99be501cd?w=800','Pace Buddy','4:40 /km');
select public._seed_athlete('a1000000-0000-4000-8000-000000000034'::uuid,'+639170000034','Xander Te','1999-06-27','male','Pickleball / padel league nights.',array['Pickleball / Padel','Badminton','Tennis'],null,'Cebu Open Doubles','2026-04-20','https://images.unsplash.com/photo-1583454110551-21f2fa2afe61?w=800','Training Partner',null);
select public._seed_athlete('a1000000-0000-4000-8000-000000000035'::uuid,'+639170000035','Yuri Espina','1992-12-09','male','Boxing / Muay Thai sparring. Respect the craft.',array['Boxing / Muay Thai','Strength','Mobility'],48.0,null,null,'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=800','Training Partner',null);
select public._seed_athlete('a1000000-0000-4000-8000-000000000036'::uuid,'+639170000036','Zack Neri','1996-04-04','male','Hyrox + CrossFit. Race nerves welcome.',array['Hyrox','CrossFit','Strength'],53.5,'Cebu Hyrox','2026-05-10','https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=800','Race Prep',null);
select public._seed_athlete('a1000000-0000-4000-8000-000000000037'::uuid,'+639170000037','Anton Ramas','2000-08-13','male','Trail ultras + hiking Manunggal.',array['Trail Running','Ultrarunning','Hiking'],55.0,'Manunggal Ultra','2026-09-12','https://images.unsplash.com/photo-1506794778202-cad84cf45f1d?w=800','Race Prep','5:50 /km');
select public._seed_athlete('a1000000-0000-4000-8000-000000000038'::uuid,'+639170000038','Benji Lao','1997-02-28','male','Climbing + calisthenics evenings.',array['Climbing','Calisthenics','Mobility'],null,null,null,'https://images.unsplash.com/photo-1539571696357-5a69c17a67c6?w=800','Training Partner',null);
select public._seed_athlete('a1000000-0000-4000-8000-000000000039'::uuid,'+639170000039','Carlo Ming','1993-09-05','male','Football Sundays + road runs.',array['Football','Futsal','Road Running'],49.0,null,null,'https://images.unsplash.com/photo-1568602471122-7832951cc4c5?w=800','Pace Buddy','5:25 /km');
select public._seed_athlete('a1000000-0000-4000-8000-000000000040'::uuid,'+639170000040','Diego Yap','1998-07-21','male','Surfing when swell hits + skate sessions.',array['Surfing','Skateboarding','Open Water'],null,null,null,'https://images.unsplash.com/photo-1492562080023-ab3db95bfbce?w=800','Training Partner',null);

drop function if exists public._seed_athlete(
  uuid, text, text, date, text, text, text[], numeric, text, date, text
);
drop function if exists public._seed_athlete(
  uuid, text, text, date, text, text, text[], numeric, text, date, text, text, text
);

-- ========== 20241219000013_fix_seed_athlete_photos.sql ==========
-- Fix Cebu seed profile photos: replace 404s and gender-mismatched Unsplash URLs.
-- Names + gender labels were already correct (20 female / 20 male); many photos were not.
-- Photos remain external Unsplash URLs (not Supabase Storage objects). Safe to re-run.

update public.profiles as p
set
  photo_urls = v.photo_urls,
  updated_at = now()
from (
  values
    -- Female 001–010
    ('a1000000-0000-4000-8000-000000000001'::uuid, array['https://images.unsplash.com/photo-1594381898411-846e7d193883?w=800']::text[]),
    ('a1000000-0000-4000-8000-000000000002'::uuid, array['https://images.unsplash.com/photo-1606902965551-dce093cda6e7?w=800']::text[]),
    ('a1000000-0000-4000-8000-000000000003'::uuid, array['https://images.unsplash.com/photo-1548690312-e3b507d8c110?w=800']::text[]),
    ('a1000000-0000-4000-8000-000000000004'::uuid, array['https://images.unsplash.com/photo-1518611012118-696072aa579a?w=800']::text[]),
    ('a1000000-0000-4000-8000-000000000005'::uuid, array['https://images.unsplash.com/photo-1571019613454-1cb2f99b2d8b?w=800']::text[]),
    ('a1000000-0000-4000-8000-000000000006'::uuid, array['https://images.unsplash.com/photo-1518310383802-640c2de311b2?w=800']::text[]),
    ('a1000000-0000-4000-8000-000000000007'::uuid, array['https://images.unsplash.com/photo-1541625602330-2277a4c46182?w=800']::text[]),
    ('a1000000-0000-4000-8000-000000000008'::uuid, array['https://images.unsplash.com/photo-1434682881908-b43d0467b798?w=800']::text[]),
    ('a1000000-0000-4000-8000-000000000009'::uuid, array['https://images.unsplash.com/photo-1529626455594-4ff0802cfb7e?w=800']::text[]),
    ('a1000000-0000-4000-8000-000000000010'::uuid, array['https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=800']::text[]),
    -- Male 011–020
    ('a1000000-0000-4000-8000-000000000011'::uuid, array['https://images.unsplash.com/photo-1579758629938-03607ccdbaba?w=800']::text[]),
    ('a1000000-0000-4000-8000-000000000012'::uuid, array['https://images.unsplash.com/photo-1594737625785-a6cbdabd333c?w=800']::text[]),
    ('a1000000-0000-4000-8000-000000000013'::uuid, array['https://images.unsplash.com/photo-1605296867304-46d5465a13f1?w=800']::text[]),
    ('a1000000-0000-4000-8000-000000000014'::uuid, array['https://images.unsplash.com/photo-1567013127542-490d757e51fc?w=800']::text[]),
    ('a1000000-0000-4000-8000-000000000015'::uuid, array['https://images.unsplash.com/photo-1581009146145-b5ef050c2e1e?w=800']::text[]),
    ('a1000000-0000-4000-8000-000000000016'::uuid, array['https://images.unsplash.com/photo-1549476464-37392f717541?w=800']::text[]),
    ('a1000000-0000-4000-8000-000000000017'::uuid, array['https://images.unsplash.com/photo-1611672585731-fa10603fb9e0?w=800']::text[]),
    ('a1000000-0000-4000-8000-000000000018'::uuid, array['https://images.unsplash.com/photo-1556817411-31ae72fa3ea0?w=800']::text[]),
    ('a1000000-0000-4000-8000-000000000019'::uuid, array['https://images.unsplash.com/photo-1599058917212-d750089bc07e?w=800']::text[]),
    ('a1000000-0000-4000-8000-000000000020'::uuid, array['https://images.unsplash.com/photo-1597452485669-2c7bb5fef90d?w=800']::text[]),
    -- Female 021–030
    ('a1000000-0000-4000-8000-000000000021'::uuid, array['https://images.unsplash.com/photo-1524504388940-b1c1722653e1?w=800']::text[]),
    ('a1000000-0000-4000-8000-000000000022'::uuid, array['https://images.unsplash.com/photo-1488426862026-3ee34a7d66df?w=800']::text[]),
    ('a1000000-0000-4000-8000-000000000023'::uuid, array['https://images.unsplash.com/photo-1544005313-94ddf0286df2?w=800']::text[]),
    ('a1000000-0000-4000-8000-000000000024'::uuid, array['https://images.unsplash.com/photo-1531746020798-e6953c6e8e04?w=800']::text[]),
    ('a1000000-0000-4000-8000-000000000025'::uuid, array['https://images.unsplash.com/photo-1580489944761-15a19d654956?w=800']::text[]),
    ('a1000000-0000-4000-8000-000000000026'::uuid, array['https://images.unsplash.com/photo-1438761681033-6461ffad8d80?w=800']::text[]),
    ('a1000000-0000-4000-8000-000000000027'::uuid, array['https://images.unsplash.com/photo-1548142813-c348350df52b?w=800']::text[]),
    ('a1000000-0000-4000-8000-000000000028'::uuid, array['https://images.unsplash.com/photo-1531123897727-8f129e1688ce?w=800']::text[]),
    ('a1000000-0000-4000-8000-000000000029'::uuid, array['https://images.unsplash.com/photo-1554151228-14d9def656e4?w=800']::text[]),
    ('a1000000-0000-4000-8000-000000000030'::uuid, array['https://images.unsplash.com/photo-1508214751196-bcfd4ca60f91?w=800']::text[]),
    -- Male 031–040
    ('a1000000-0000-4000-8000-000000000031'::uuid, array['https://images.unsplash.com/photo-1530549387789-4c1017266635?w=800']::text[]),
    ('a1000000-0000-4000-8000-000000000032'::uuid, array['https://images.unsplash.com/photo-1571019614242-c5c5dee9f50b?w=800']::text[]),
    ('a1000000-0000-4000-8000-000000000033'::uuid, array['https://images.unsplash.com/photo-1517838277536-f5f99be501cd?w=800']::text[]),
    ('a1000000-0000-4000-8000-000000000034'::uuid, array['https://images.unsplash.com/photo-1583454110551-21f2fa2afe61?w=800']::text[]),
    ('a1000000-0000-4000-8000-000000000035'::uuid, array['https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=800']::text[]),
    ('a1000000-0000-4000-8000-000000000036'::uuid, array['https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=800']::text[]),
    ('a1000000-0000-4000-8000-000000000037'::uuid, array['https://images.unsplash.com/photo-1506794778202-cad84cf45f1d?w=800']::text[]),
    ('a1000000-0000-4000-8000-000000000038'::uuid, array['https://images.unsplash.com/photo-1539571696357-5a69c17a67c6?w=800']::text[]),
    ('a1000000-0000-4000-8000-000000000039'::uuid, array['https://images.unsplash.com/photo-1568602471122-7832951cc4c5?w=800']::text[]),
    ('a1000000-0000-4000-8000-000000000040'::uuid, array['https://images.unsplash.com/photo-1492562080023-ab3db95bfbce?w=800']::text[])
) as v(id, photo_urls)
where p.id = v.id;

-- ========== 20241219000014_seed_matched_demo_athletes.sql ==========
-- Seed 10 more Cebu athletes (041–050) with mutual likes/matches for Matches + chat demos.
-- Phones continue the +6391700000NN seed pattern (add as Auth → Phone → Test Phone Numbers to sign in).
-- Also wires the documented demo test phone (+639171234567) when that auth user already exists.
-- Safe to re-run (upserts profiles; swipes/matches/messages are idempotent).

create or replace function public._seed_athlete(
  p_id uuid,
  p_phone text,
  p_name text,
  p_birth date,
  p_gender text,
  p_bio text,
  p_sports text[],
  p_vo2max numeric,
  p_race_name text,
  p_race_date date,
  p_photo text,
  p_looking_for text default null,
  p_easy_pace text default null
) returns void
language plpgsql
security definer
set search_path = public, auth
as $$
begin
  insert into auth.users (
    instance_id, id, aud, role, phone, phone_confirmed_at,
    raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
    is_sso_user, is_anonymous
  ) values (
    '00000000-0000-0000-0000-000000000000',
    p_id, 'authenticated', 'authenticated', p_phone, now(),
    '{"provider":"phone","providers":["phone"]}'::jsonb,
    jsonb_build_object('display_name', p_name),
    now(), now(), false, false
  )
  on conflict (id) do nothing;

  insert into public.profiles (
    id, display_name, birth_date, gender, bio, city, sports,
    vo2max, race_name, race_date, photo_urls, looking_for, easy_pace,
    onboarding_complete
  ) values (
    p_id, p_name, p_birth, p_gender, p_bio, 'Cebu City', p_sports,
    p_vo2max, p_race_name, p_race_date, array[p_photo],
    p_looking_for, p_easy_pace, true
  )
  on conflict (id) do update set
    display_name = excluded.display_name,
    birth_date = excluded.birth_date,
    gender = excluded.gender,
    bio = excluded.bio,
    city = excluded.city,
    sports = excluded.sports,
    vo2max = excluded.vo2max,
    race_name = excluded.race_name,
    race_date = excluded.race_date,
    photo_urls = excluded.photo_urls,
    looking_for = excluded.looking_for,
    easy_pace = excluded.easy_pace,
    onboarding_complete = true,
    updated_at = now();
end;
$$;

-- Female 041–045
select public._seed_athlete(
  'a1000000-0000-4000-8000-000000000041'::uuid, '+639170000041',
  'Eva Lim', '1998-06-14', 'female',
  'SRP long runs + Hyrox weekends. Need a consistent pace buddy.',
  array['Road Running','Hyrox','Strength'], 49.5, 'Cebu Marathon', '2026-03-15',
  'https://images.unsplash.com/photo-1573496359142-b8d87734a5a2?w=800',
  'Pace Buddy', '5:15 /km'
);
select public._seed_athlete(
  'a1000000-0000-4000-8000-000000000042'::uuid, '+639170000042',
  'Grace Chua', '1996-02-28', 'female',
  'Open-water + brick sessions. Looking for a 70.3 training pack.',
  array['Open Water','Triathlon','Road Cycling'], 52.0, 'Cobra Ironman 70.3', '2026-08-02',
  'https://images.unsplash.com/photo-1487412720507-e7ab37603c6f?w=800',
  'Race Prep', '1:42 /100m'
);
select public._seed_athlete(
  'a1000000-0000-4000-8000-000000000043'::uuid, '+639170000043',
  'Ivy Sy', '1999-11-09', 'female',
  'Bouldering evenings at Ayala. Soft-tissue care non-negotiable.',
  array['Climbing','Yoga','Mobility'], null, null, null,
  'https://images.unsplash.com/photo-1607746882042-944635dfe10e?w=800',
  'Training Partner', null
);
select public._seed_athlete(
  'a1000000-0000-4000-8000-000000000044'::uuid, '+639170000044',
  'Kara Ban', '1995-04-21', 'female',
  'Volleyball + strength. Looking for pickup games in Cebu.',
  array['Volleyball','Strength','Running'], 43.0, null, null,
  'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=800',
  'Training Partner', null
);
select public._seed_athlete(
  'a1000000-0000-4000-8000-000000000045'::uuid, '+639170000045',
  'Lena Dy', '2000-08-03', 'female',
  'Dance fitness + easy 10Ks. Sunshine sessions preferred.',
  array['Dance','Pilates','Road Running'], 40.5, null, null,
  'https://images.unsplash.com/photo-1502823403499-6ccfcf4fb453?w=800',
  'Pace Buddy', '6:00 /km'
);

-- Male 046–050
select public._seed_athlete(
  'a1000000-0000-4000-8000-000000000046'::uuid, '+639170000046',
  'Felix Tan', '1997-01-17', 'male',
  'Tempo Wednesdays on SRP. Happy to pace a long run.',
  array['Road Running','Strength Training','Hyrox'], 54.0, 'Cebu Marathon', '2026-03-15',
  'https://images.unsplash.com/photo-1570295999919-56ceb5ecca61?w=800',
  'Pace Buddy', '4:55 /km'
);
select public._seed_athlete(
  'a1000000-0000-4000-8000-000000000047'::uuid, '+639170000047',
  'Hiro Go', '1994-09-12', 'male',
  'Tri brick Saturdays. Ocean swim + bike out to Cordova.',
  array['Triathlon','Swimming','Road Cycling'], 57.5, 'Cobra Ironman 70.3', '2026-08-02',
  'https://images.unsplash.com/photo-1463453091185-61582044d556?w=800',
  'Race Prep', '4:50 /km'
);
select public._seed_athlete(
  'a1000000-0000-4000-8000-000000000048'::uuid, '+639170000048',
  'Ian Ong', '1998-12-05', 'male',
  'Boxing / Muay Thai sparring. Pads and footwork welcome.',
  array['Boxing / Muay Thai','Strength','Mobility'], 46.5, null, null,
  'https://images.unsplash.com/photo-1519085360753-af0119f7cbe7?w=800',
  'Training Partner', null
);
select public._seed_athlete(
  'a1000000-0000-4000-8000-000000000049'::uuid, '+639170000049',
  'Jules Te', '1996-05-30', 'male',
  'Basketball pickup + futsal midweek. Looking for a consistent crew.',
  array['Basketball','Futsal','Running'], 48.0, null, null,
  'https://images.unsplash.com/photo-1552374196-c4e7ffc6e126?w=800',
  'Training Partner', '5:35 /km'
);
select public._seed_athlete(
  'a1000000-0000-4000-8000-000000000050'::uuid, '+639170000050',
  'Kyle Yu', '1993-03-08', 'male',
  'Gravel loops + hiking Manunggal. Paceline Saturdays.',
  array['Gravel Cycling','Hiking','Road Cycling'], 51.0, 'Tour de Cebu', '2026-06-14',
  'https://images.unsplash.com/photo-1547425260-76bcadfb4f2c?w=800',
  'Race Prep', '5:20 /km'
);

-- Mutual likes among the new 10 (trigger creates matches).
-- Pairs:
--   Eva ↔ Felix, Eva ↔ Hiro, Eva ↔ Grace
--   Grace ↔ Hiro
--   Ivy ↔ Ian
--   Kara ↔ Jules
--   Lena ↔ Kyle
insert into public.swipes (swiper_id, target_id, direction)
values
  ('a1000000-0000-4000-8000-000000000041'::uuid, 'a1000000-0000-4000-8000-000000000046'::uuid, 'like'),
  ('a1000000-0000-4000-8000-000000000046'::uuid, 'a1000000-0000-4000-8000-000000000041'::uuid, 'like'),
  ('a1000000-0000-4000-8000-000000000041'::uuid, 'a1000000-0000-4000-8000-000000000047'::uuid, 'like'),
  ('a1000000-0000-4000-8000-000000000047'::uuid, 'a1000000-0000-4000-8000-000000000041'::uuid, 'like'),
  ('a1000000-0000-4000-8000-000000000041'::uuid, 'a1000000-0000-4000-8000-000000000042'::uuid, 'like'),
  ('a1000000-0000-4000-8000-000000000042'::uuid, 'a1000000-0000-4000-8000-000000000041'::uuid, 'like'),
  ('a1000000-0000-4000-8000-000000000042'::uuid, 'a1000000-0000-4000-8000-000000000047'::uuid, 'like'),
  ('a1000000-0000-4000-8000-000000000047'::uuid, 'a1000000-0000-4000-8000-000000000042'::uuid, 'like'),
  ('a1000000-0000-4000-8000-000000000043'::uuid, 'a1000000-0000-4000-8000-000000000048'::uuid, 'like'),
  ('a1000000-0000-4000-8000-000000000048'::uuid, 'a1000000-0000-4000-8000-000000000043'::uuid, 'like'),
  ('a1000000-0000-4000-8000-000000000044'::uuid, 'a1000000-0000-4000-8000-000000000049'::uuid, 'like'),
  ('a1000000-0000-4000-8000-000000000049'::uuid, 'a1000000-0000-4000-8000-000000000044'::uuid, 'like'),
  ('a1000000-0000-4000-8000-000000000045'::uuid, 'a1000000-0000-4000-8000-000000000050'::uuid, 'like'),
  ('a1000000-0000-4000-8000-000000000050'::uuid, 'a1000000-0000-4000-8000-000000000045'::uuid, 'like')
on conflict (swiper_id, target_id) do update
  set direction = excluded.direction;

-- Starter chat on Eva ↔ Felix so Matches → Chat has content.
insert into public.messages (match_id, sender_id, body)
select m.id,
       'a1000000-0000-4000-8000-000000000041'::uuid,
       'Hey Felix — still on for an SRP long run Sunday?'
from public.matches m
where m.user_a = 'a1000000-0000-4000-8000-000000000041'::uuid
  and m.user_b = 'a1000000-0000-4000-8000-000000000046'::uuid
  and not exists (
    select 1 from public.messages msg
    where msg.match_id = m.id
      and msg.sender_id = 'a1000000-0000-4000-8000-000000000041'::uuid
      and msg.body = 'Hey Felix — still on for an SRP long run Sunday?'
  );

insert into public.messages (match_id, sender_id, body)
select m.id,
       'a1000000-0000-4000-8000-000000000046'::uuid,
       'Yes! 5:30am at the SRP start. Easy 16k.'
from public.matches m
where m.user_a = 'a1000000-0000-4000-8000-000000000041'::uuid
  and m.user_b = 'a1000000-0000-4000-8000-000000000046'::uuid
  and not exists (
    select 1 from public.messages msg
    where msg.match_id = m.id
      and msg.sender_id = 'a1000000-0000-4000-8000-000000000046'::uuid
      and msg.body = 'Yes! 5:30am at the SRP start. Easy 16k.'
  );

-- If the documented Dashboard test phone already signed up, give them Matches too.
do $$
declare
  demo_id uuid;
  partner uuid;
begin
  select u.id into demo_id
  from auth.users u
  where u.phone in ('+639171234567', '639171234567')
  limit 1;

  if demo_id is null then
    return;
  end if;

  -- Skip if demo_id is one of the new seed UUIDs (already matched above).
  if demo_id in (
    'a1000000-0000-4000-8000-000000000041'::uuid,
    'a1000000-0000-4000-8000-000000000042'::uuid,
    'a1000000-0000-4000-8000-000000000043'::uuid,
    'a1000000-0000-4000-8000-000000000044'::uuid,
    'a1000000-0000-4000-8000-000000000045'::uuid,
    'a1000000-0000-4000-8000-000000000046'::uuid,
    'a1000000-0000-4000-8000-000000000047'::uuid,
    'a1000000-0000-4000-8000-000000000048'::uuid,
    'a1000000-0000-4000-8000-000000000049'::uuid,
    'a1000000-0000-4000-8000-000000000050'::uuid
  ) then
    return;
  end if;

  -- Ensure a readable profile exists (do not overwrite an existing completed profile).
  insert into public.profiles (
    id, display_name, birth_date, gender, bio, city, sports,
    vo2max, looking_for, easy_pace, photo_urls, onboarding_complete
  ) values (
    demo_id, 'Demo Host', '1997-04-04', 'prefer_not',
    'Documented test-phone demo account. Matched with seed athletes for Matches/chat.',
    'Cebu City', array['Road Running','Hyrox','Strength'],
    49.0, 'Training Partner', '5:20 /km',
    array['https://images.unsplash.com/photo-1570295999919-56ceb5ecca61?w=800'],
    true
  )
  on conflict (id) do nothing;

  foreach partner in array array[
    'a1000000-0000-4000-8000-000000000041'::uuid, -- Eva
    'a1000000-0000-4000-8000-000000000042'::uuid, -- Grace
    'a1000000-0000-4000-8000-000000000046'::uuid  -- Felix
  ]
  loop
    if partner = demo_id then
      continue;
    end if;
    insert into public.swipes (swiper_id, target_id, direction)
    values
      (demo_id, partner, 'like'),
      (partner, demo_id, 'like')
    on conflict (swiper_id, target_id) do update
      set direction = excluded.direction;
  end loop;
end;
$$;

drop function if exists public._seed_athlete(
  uuid, text, text, date, text, text, text[], numeric, text, date, text
);
drop function if exists public._seed_athlete(
  uuid, text, text, date, text, text, text[], numeric, text, date, text, text, text
);

commit;
