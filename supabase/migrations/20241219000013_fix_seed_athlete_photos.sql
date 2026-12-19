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
