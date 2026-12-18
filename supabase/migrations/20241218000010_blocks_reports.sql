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

-- Blocks: blocker can read / insert / delete own rows. Blocked user can see
-- if they were blocked (needed so chat can refuse either direction).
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

-- Reports: reporter can insert and read own reports only (no public feed).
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

-- Helper: true when either user has blocked the other.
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

-- Refuse messages when either participant has blocked the other.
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
