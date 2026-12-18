-- MVP: allow completing onboarding without photos (Storage / picker may fail on device).
-- Photos remain capped at 5 when present.

alter table public.profiles
  drop constraint if exists profiles_photos_min_when_complete;
