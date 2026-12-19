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
