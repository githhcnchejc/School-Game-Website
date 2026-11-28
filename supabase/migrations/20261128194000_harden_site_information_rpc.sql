create or replace function private.admin_set_site_information(content_value text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  caller_id uuid := (select auth.uid());
begin
  if caller_id is null or not private.is_site_admin() then
    raise insufficient_privilege using message = 'Administrator access required.';
  end if;

  if pg_catalog.char_length(coalesce(content_value, '')) > 20000 then
    raise check_violation using message = 'Information must be 20,000 characters or fewer.';
  end if;

  insert into public.site_information (id, content, updated_at, updated_by)
  values (1, coalesce(content_value, ''), pg_catalog.now(), caller_id)
  on conflict (id) do update
    set content = excluded.content,
        updated_at = excluded.updated_at,
        updated_by = excluded.updated_by;

  return pg_catalog.jsonb_build_object('ok', true, 'content', coalesce(content_value, ''));
end;
$function$;

revoke all on function private.admin_set_site_information(text) from public, anon, authenticated;
grant execute on function private.admin_set_site_information(text) to authenticated;

create or replace function public.admin_set_site_information(new_content text)
returns jsonb
language sql
security invoker
set search_path = ''
as $function$
  select private.admin_set_site_information(new_content);
$function$;

revoke all on function public.admin_set_site_information(text) from public, anon;
grant execute on function public.admin_set_site_information(text) to authenticated;
