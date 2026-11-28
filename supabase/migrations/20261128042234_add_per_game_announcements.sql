alter table public.games
  add column game_announcement text not null default '';

alter table public.games
  add constraint games_game_announcement_length
  check (pg_catalog.char_length(game_announcement) <= 500);

create or replace function private.get_game_source_for_owner_edit(target_game_id text, owner_code text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  game_source text;
  game_announcement text;
begin
  if (select auth.uid()) is null then
    raise insufficient_privilege using message = 'A signed-in player is required.';
  end if;
  if not exists (select 1 from private.game_owner_edit_codes c where c.game_id = target_game_id) then
    return pg_catalog.jsonb_build_object('ok', false, 'error', 'An administrator has not set an editing code for this game yet.');
  end if;
  if not private.verify_game_owner_edit_code(target_game_id, owner_code) then
    return pg_catalog.jsonb_build_object('ok', false, 'error', 'Incorrect game editing code or too many attempts. Try again later if locked.');
  end if;
  select g.code, g.game_announcement into game_source, game_announcement
  from public.games g where g.id = target_game_id;
  if not found then
    return pg_catalog.jsonb_build_object('ok', false, 'error', 'Game not found.');
  end if;
  return pg_catalog.jsonb_build_object('ok', true, 'code', game_source, 'announcement', game_announcement);
end;
$function$;

create or replace function private.update_game_content_with_owner_code(
  target_game_id text, owner_code text, new_source text, new_announcement text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  affected integer;
begin
  if (select auth.uid()) is null then
    raise insufficient_privilege using message = 'A signed-in player is required.';
  end if;
  if new_source is null or pg_catalog.char_length(new_source) < 1 or pg_catalog.char_length(new_source) > 200000 then
    raise invalid_parameter_value using message = 'Game source must be between 1 and 200,000 characters.';
  end if;
  if new_announcement is null or pg_catalog.char_length(new_announcement) > 500 then
    raise invalid_parameter_value using message = 'Announcement must be 500 characters or less.';
  end if;
  if not private.verify_game_owner_edit_code(target_game_id, owner_code) then
    return pg_catalog.jsonb_build_object('ok', false, 'error', 'Incorrect game editing code or too many attempts. Try again later if locked.');
  end if;
  update public.games
  set code = new_source, game_announcement = new_announcement
  where id = target_game_id;
  get diagnostics affected = row_count;
  if affected <> 1 then
    return pg_catalog.jsonb_build_object('ok', false, 'error', 'Game not found or could not be updated.');
  end if;
  return pg_catalog.jsonb_build_object('ok', true);
end;
$function$;

revoke all on function private.update_game_content_with_owner_code(text,text,text,text) from public, anon, authenticated;
grant execute on function private.get_game_source_for_owner_edit(text,text) to authenticated;
grant execute on function private.update_game_content_with_owner_code(text,text,text,text) to authenticated;

create or replace function public.update_game_content_with_owner_code(
  target_game_id text, owner_code text, new_source text, new_announcement text
)
returns jsonb
language sql
security invoker
set search_path = ''
as $function$
  select private.update_game_content_with_owner_code(target_game_id, owner_code, new_source, new_announcement);
$function$;

revoke all on function public.update_game_content_with_owner_code(text,text,text,text) from public, anon;
grant execute on function public.update_game_content_with_owner_code(text,text,text,text) to authenticated;
