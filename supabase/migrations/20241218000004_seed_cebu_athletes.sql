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
