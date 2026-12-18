-- Discover show-me preference (who to swipe on). Not the athlete's own gender.

alter table public.profiles
  add column if not exists show_me text not null default 'everyone';

alter table public.profiles
  drop constraint if exists profiles_show_me_check;

alter table public.profiles
  add constraint profiles_show_me_check
  check (show_me in ('everyone', 'women', 'men'));
