-- Phase 4: match chat threads — text messages, Realtime, basic unread.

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

-- Per-participant last-read watermark for basic unread.
create table if not exists public.match_reads (
  match_id uuid not null references public.matches (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  last_read_at timestamptz not null default now(),
  primary key (match_id, user_id)
);

create index if not exists match_reads_user_idx
  on public.match_reads (user_id);

-- Sender must be a participant on the match row.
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

-- Messages: participants can read / send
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

-- Match reads: own watermark only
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

-- Realtime for live chat (safe if already added).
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
