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
