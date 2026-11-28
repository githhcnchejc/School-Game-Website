create table if not exists public.site_information (
  id smallint primary key default 1 check (id = 1),
  content text not null default '' check (pg_catalog.char_length(content) <= 20000),
  updated_at timestamptz not null default pg_catalog.now(),
  updated_by uuid references auth.users(id) on delete set null
);

alter table public.site_information enable row level security;
revoke all on table public.site_information from public, anon, authenticated;
grant select on table public.site_information to anon, authenticated;

drop policy if exists "Anyone can read site information" on public.site_information;
create policy "Anyone can read site information"
  on public.site_information
  for select
  to anon, authenticated
  using (true);

insert into public.site_information (id, content)
values (1, '')
on conflict (id) do nothing;

create or replace function public.admin_set_site_information(new_content text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  caller_id uuid := (select auth.uid());
  content_value text := coalesce(new_content, '');
begin
  if not private.is_site_admin() then
    raise insufficient_privilege using message = 'Administrator access required.';
  end if;

  if pg_catalog.char_length(content_value) > 20000 then
    raise check_violation using message = 'Information must be 20,000 characters or fewer.';
  end if;

  insert into public.site_information (id, content, updated_at, updated_by)
  values (1, content_value, pg_catalog.now(), caller_id)
  on conflict (id) do update
    set content = excluded.content,
        updated_at = excluded.updated_at,
        updated_by = excluded.updated_by;

  return pg_catalog.jsonb_build_object('ok', true, 'content', content_value);
end;
$function$;

revoke all on function public.admin_set_site_information(text) from public, anon;
grant execute on function public.admin_set_site_information(text) to authenticated;

insert into public.tab_locks (tab_key, locked, locked_until)
values ('information', false, null)
on conflict (tab_key) do nothing;
