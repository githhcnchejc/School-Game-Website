create or replace function private.admin_update_game_description(
  target_game_id text,
  new_description text
)
returns jsonb
language plpgsql
security definer
set search_path to ''
as $function$
declare
  affected integer;
begin
  if not private.is_site_admin() then
    raise insufficient_privilege using message = 'Only the administrator can edit game descriptions.';
  end if;
  if new_description is null or pg_catalog.char_length(new_description) > 2000 then
    raise invalid_parameter_value using message = 'Description must be 2,000 characters or fewer.';
  end if;
  update public.games set description = new_description where id = target_game_id;
  get diagnostics affected = row_count;
  if affected <> 1 then
    return pg_catalog.jsonb_build_object('ok', false, 'error', 'Game not found or could not be updated.');
  end if;
  return pg_catalog.jsonb_build_object('ok', true);
end;
$function$;

create or replace function private.update_game_description_with_owner_code(
  target_game_id text,
  owner_code text,
  new_description text
)
returns jsonb
language plpgsql
security definer
set search_path to ''
as $function$
declare
  affected integer;
begin
  if (select auth.uid()) is null then
    raise insufficient_privilege using message = 'A signed-in player is required.';
  end if;
  if new_description is null or pg_catalog.char_length(new_description) > 2000 then
    raise invalid_parameter_value using message = 'Description must be 2,000 characters or fewer.';
  end if;
  if not private.verify_game_owner_edit_code(target_game_id, owner_code) then
    return pg_catalog.jsonb_build_object('ok', false, 'error', 'Incorrect game editing code or too many attempts. Try again later if locked.');
  end if;
  update public.games set description = new_description where id = target_game_id;
  get diagnostics affected = row_count;
  if affected <> 1 then
    return pg_catalog.jsonb_build_object('ok', false, 'error', 'Game not found or could not be updated.');
  end if;
  return pg_catalog.jsonb_build_object('ok', true);
end;
$function$;

create or replace function public.admin_update_game_description(
  target_game_id text,
  new_description text
)
returns jsonb
language sql
security invoker
set search_path to ''
as $function$
  select private.admin_update_game_description(target_game_id, new_description);
$function$;

create or replace function public.update_game_description_with_owner_code(
  target_game_id text,
  owner_code text,
  new_description text
)
returns jsonb
language sql
security invoker
set search_path to ''
as $function$
  select private.update_game_description_with_owner_code(target_game_id, owner_code, new_description);
$function$;

revoke all on function private.admin_update_game_description(text,text) from public, anon, authenticated;
revoke all on function private.update_game_description_with_owner_code(text,text,text) from public, anon, authenticated;
grant execute on function private.admin_update_game_description(text,text) to authenticated;
grant execute on function private.update_game_description_with_owner_code(text,text,text) to authenticated;
revoke all on function public.admin_update_game_description(text,text) from public, anon;
revoke all on function public.update_game_description_with_owner_code(text,text,text) from public, anon;
grant execute on function public.admin_update_game_description(text,text) to authenticated;
grant execute on function public.update_game_description_with_owner_code(text,text,text) to authenticated;