alter function public.get_game_access_state(text) set schema private;
alter function public.set_game_access_code(text, boolean, text) set schema private;
alter function public.get_game_source(text, text) set schema private;
alter function public.moderate_creator_submission(uuid, text, text) set schema private;

grant usage on schema private to authenticated;
revoke all on function private.get_game_access_state(text) from public, anon;
revoke all on function private.set_game_access_code(text, boolean, text) from public, anon;
revoke all on function private.get_game_source(text, text) from public, anon;
revoke all on function private.moderate_creator_submission(uuid, text, text) from public, anon;
grant execute on function private.get_game_access_state(text) to authenticated;
grant execute on function private.set_game_access_code(text, boolean, text) to authenticated;
grant execute on function private.get_game_source(text, text) to authenticated;
grant execute on function private.moderate_creator_submission(uuid, text, text) to authenticated;

create or replace function public.get_game_access_state(target_game_id text)
returns jsonb language sql security invoker set search_path = ''
as $function$ select private.get_game_access_state(target_game_id); $function$;

create or replace function public.set_game_access_code(
  target_game_id text, target_enabled boolean, new_code text default null
)
returns jsonb language sql security invoker set search_path = ''
as $function$ select private.set_game_access_code(target_game_id,target_enabled,new_code); $function$;

create or replace function public.get_game_source(target_game_id text, access_code text default null)
returns jsonb language sql security invoker set search_path = ''
as $function$ select private.get_game_source(target_game_id,access_code); $function$;

create or replace function public.moderate_creator_submission(
  target_submission_id uuid, decision text, review_note text default ''
)
returns text language sql security invoker set search_path = ''
as $function$ select private.moderate_creator_submission(target_submission_id,decision,review_note); $function$;

revoke all on function public.get_game_access_state(text) from public, anon;
revoke all on function public.set_game_access_code(text, boolean, text) from public, anon;
revoke all on function public.get_game_source(text, text) from public, anon;
revoke all on function public.moderate_creator_submission(uuid, text, text) from public, anon;
grant execute on function public.get_game_access_state(text) to authenticated;
grant execute on function public.set_game_access_code(text, boolean, text) to authenticated;
grant execute on function public.get_game_source(text, text) to authenticated;
grant execute on function public.moderate_creator_submission(uuid, text, text) to authenticated;