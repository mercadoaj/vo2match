-- Phase 3: create matches when a swipe is updated to like, and enable Realtime.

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

-- Realtime celebration on new matches (safe if already added).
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
