-- Migration: coachpro_share_links (already applied in production).
create table public.coachpro_shared_content (
 token uuid primary key default gen_random_uuid(),
 owner_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
 payload jsonb not null check (jsonb_typeof(payload)='object' and payload->>'format'='coach-pro-share' and payload->>'version'='1' and payload->>'type' in ('task','session') and octet_length(payload::text)<=262144),
 expires_at timestamptz not null default (now()+interval '7 days')
);
alter table public.coachpro_shared_content enable row level security;
revoke all on public.coachpro_shared_content from public, anon, authenticated;
grant insert(token,payload) on public.coachpro_shared_content to authenticated;
grant select(token,payload,expires_at) on public.coachpro_shared_content to anon,authenticated;
create policy coachpro_share_insert on public.coachpro_shared_content for insert to authenticated with check ((select auth.uid())=owner_id and expires_at<=now()+interval '7 days');
create policy coachpro_share_read on public.coachpro_shared_content for select to anon,authenticated using (expires_at>now() and token::text=(select current_setting('coachpro.share_token',true)));
create function public.coachpro_read_share(p_token uuid) returns jsonb language plpgsql volatile security invoker set search_path='' as $$
declare result jsonb;
begin
 perform pg_catalog.set_config('coachpro.share_token',p_token::text,true);
 select payload into result from public.coachpro_shared_content where token=p_token and expires_at>now();
 perform pg_catalog.set_config('coachpro.share_token','',true);
 return result;
end;
$$;
revoke all on function public.coachpro_read_share(uuid) from public,anon,authenticated;
grant execute on function public.coachpro_read_share(uuid) to anon,authenticated;
create index coachpro_shared_content_owner_idx on public.coachpro_shared_content(owner_id);
