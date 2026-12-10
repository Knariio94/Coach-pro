-- Coach Pro V0.81. Run in your own Supabase SQL Editor.
-- No data is sent until the user signs in and explicitly uploads.
begin;
create table if not exists public.coachpro_snapshots (
 user_id uuid primary key references auth.users(id) on delete cascade,
 revision uuid not null,
 snapshot jsonb not null check (jsonb_typeof(snapshot) = 'object'),
 updated_at timestamptz not null default now()
);
alter table public.coachpro_snapshots enable row level security;
revoke all on public.coachpro_snapshots from public, anon, authenticated;
grant select, insert, update on public.coachpro_snapshots to authenticated;
drop policy if exists coachpro_read_own on public.coachpro_snapshots;
drop policy if exists coachpro_insert_own on public.coachpro_snapshots;
drop policy if exists coachpro_update_own on public.coachpro_snapshots;
create policy coachpro_read_own on public.coachpro_snapshots for select to authenticated using ((select auth.uid()) = user_id);
create policy coachpro_insert_own on public.coachpro_snapshots for insert to authenticated with check ((select auth.uid()) = user_id);
create policy coachpro_update_own on public.coachpro_snapshots for update to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
commit;
