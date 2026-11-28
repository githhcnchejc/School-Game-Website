create table if not exists public.site_announcements (
  id smallint primary key default 1 check (id = 1),
  message text not null check (pg_catalog.char_length(message) between 1 and 500),
  updated_at timestamptz not null default pg_catalog.now(),
  updated_by uuid references auth.users(id) on delete set null
);

alter table public.site_announcements enable row level security;
revoke all on table public.site_announcements from public, anon, authenticated;
grant select on table public.site_announcements to anon, authenticated;

drop policy if exists "Anyone can read the active site announcement" on public.site_announcements;
create policy "Anyone can read the active site announcement"
  on public.site_announcements
  for select
  to anon, authenticated
  using (true);

create or replace function public.admin_set_site_announcement(new_message text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  caller_id uuid := (select auth.uid());
  cleaned text := pg_catalog.btrim(coalesce(new_message, ''));
begin
  if caller_id is distinct from '8a810190-e5e0-4c27-a4fc-d63df4ff7149'::uuid then
    raise insufficient_privilege using message = 'Administrator access required.';
  end if;

  if pg_catalog.char_length(cleaned) > 500 then
    raise check_violation using message = 'Announcements must be 500 characters or fewer.';
  end if;

  if cleaned = '' then
    delete from public.site_announcements where id = 1;
    return pg_catalog.jsonb_build_object('ok', true, 'message', null);
  end if;

  insert into public.site_announcements (id, message, updated_at, updated_by)
  values (1, cleaned, pg_catalog.now(), caller_id)
  on conflict (id) do update
    set message = excluded.message,
        updated_at = excluded.updated_at,
        updated_by = excluded.updated_by;

  return pg_catalog.jsonb_build_object('ok', true, 'message', cleaned);
end;
$function$;

revoke all on function public.admin_set_site_announcement(text) from public, anon;
grant execute on function public.admin_set_site_announcement(text) to authenticated;

do $publication$
begin
  if not exists (select 1 from pg_catalog.pg_publication where pubname = 'supabase_realtime') then
    execute 'create publication supabase_realtime';
  end if;
  if not exists (
    select 1 from pg_catalog.pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'site_announcements'
  ) then
    execute 'alter publication supabase_realtime add table public.site_announcements';
  end if;
end;
$publication$;
