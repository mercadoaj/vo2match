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
