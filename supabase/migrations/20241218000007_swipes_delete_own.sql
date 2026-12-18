-- Allow athletes to clear their own like/pass history (reset Discover deck).

drop policy if exists "Users delete own swipes" on public.swipes;
create policy "Users delete own swipes"
  on public.swipes for delete
  to authenticated
  using (auth.uid() = swiper_id);
