-- Shared Owner Code allows anyone who knows the administrator-configured code to edit published game source.
-- The code itself is never stored or returned; only a bcrypt hash is stored in the private schema.

create table if not exists private.game_owner_code_settings (
  singleton boolean primary key default true check (singleton = true),
  code_hash text not null,
  updated_at timestamptz not null default now(),
  updated_by uuid not null references auth.users(id)
);
alter table private.game_owner_code_settings enable row level security;
revoke all on table private.game_owner_code_settings from public, anon, authenticated;

create table if not exists private.game_owner_code_attempts (
  user_id uuid primary key references auth.users(id) on delete cascade,
  failed_count integer not null default 0 check (failed_count >= 0),
  window_started_at timestamptz not null default now(),
  blocked_until timestamptz
);
alter table private.game_owner_code_attempts enable row level security;
revoke all on table private.game_owner_code_attempts from public, anon, authenticated;

create or replace function private.verify_game_owner_code(candidate_code text)
returns boolean
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_user_id uuid := (select auth.uid());
  v_hash text;
  v_attempt private.game_owner_code_attempts%rowtype;
  v_now timestamptz := pg_catalog.now();
  v_next_count integer;
begin
  if v_user_id is null or candidate_code is null or pg_catalog.char_length(candidate_code) > 64 then
    return false;
  end if;

  select s.code_hash into v_hash
  from private.game_owner_code_settings s
  where s.singleton = true;
  if not found then return false; end if;

  select a.* into v_attempt
  from private.game_owner_code_attempts a
  where a.user_id = v_user_id
  for update;

  if found and v_attempt.blocked_until is not null and v_attempt.blocked_until > v_now then
    return false;
  end if;

  if extensions.crypt(candidate_code, v_hash) = v_hash then
    delete from private.game_owner_code_attempts where user_id = v_user_id;
    return true;
  end if;

  if found and v_attempt.window_started_at >= v_now - interval '15 minutes' then
    v_next_count := v_attempt.failed_count + 1;
    update private.game_owner_code_attempts
    set failed_count = v_next_count,
        blocked_until = case when v_next_count >= 5 then v_now + interval '15 minutes' else null end
    where user_id = v_user_id;
  else
    v_next_count := 1;
    insert into private.game_owner_code_attempts(user_id, failed_count, window_started_at, blocked_until)
    values(v_user_id, 1, v_now, null)
    on conflict (user_id) do update
      set failed_count = 1, window_started_at = v_now, blocked_until = null;
  end if;

  return false;
end;
$function$;
revoke all on function private.verify_game_owner_code(text) from public, anon, authenticated;

create or replace function private.set_game_owner_code(new_code text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
begin
  if (select auth.uid()) is distinct from '8a810190-e5e0-4c27-a4fc-d63df4ff7149'::uuid then
    raise insufficient_privilege using message = 'Only the designated administrator can change the Owner Code.';
  end if;
  if new_code is null or pg_catalog.char_length(new_code) < 8 or pg_catalog.char_length(new_code) > 64 then
    raise invalid_parameter_value using message = 'Owner Codes must be 8 to 64 characters.';
  end if;

  insert into private.game_owner_code_settings(singleton, code_hash, updated_at, updated_by)
  values(true, extensions.crypt(new_code, extensions.gen_salt('bf', 12)), pg_catalog.now(), (select auth.uid()))
  on conflict (singleton) do update
    set code_hash = excluded.code_hash,
        updated_at = excluded.updated_at,
        updated_by = excluded.updated_by;

  delete from private.game_owner_code_attempts;
  return pg_catalog.jsonb_build_object('ok', true);
end;
$function$;

create or replace function private.get_game_source_for_owner_edit(target_game_id text, owner_code text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  game_source text;
begin
  if (select auth.uid()) is null then
    raise insufficient_privilege using message = 'A signed-in player is required.';
  end if;
  if not exists (select 1 from private.game_owner_code_settings where singleton = true) then
    return pg_catalog.jsonb_build_object('ok', false, 'error', 'Owner Code has not been set by an administrator.');
  end if;
  if not private.verify_game_owner_code(owner_code) then
    return pg_catalog.jsonb_build_object('ok', false, 'error', 'Incorrect Owner Code or too many attempts. Try again later if locked.');
  end if;

  select g.code into game_source
  from public.games g
  where g.id = target_game_id;
  if not found then
    return pg_catalog.jsonb_build_object('ok', false, 'error', 'Game not found.');
  end if;

  return pg_catalog.jsonb_build_object('ok', true, 'code', game_source);
end;
$function$;

create or replace function private.update_game_source_with_owner_code(target_game_id text, owner_code text, new_source text)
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
  if not private.verify_game_owner_code(owner_code) then
    return pg_catalog.jsonb_build_object('ok', false, 'error', 'Incorrect Owner Code or too many attempts. Try again later if locked.');
  end if;

  update public.games
  set code = new_source
  where id = target_game_id;
  get diagnostics affected = row_count;
  if affected <> 1 then
    return pg_catalog.jsonb_build_object('ok', false, 'error', 'Game not found or could not be updated.');
  end if;

  return pg_catalog.jsonb_build_object('ok', true);
end;
$function$;

create or replace function public.set_game_owner_code(new_code text)
returns jsonb
language sql
security invoker
set search_path = ''
as $function$
  select private.set_game_owner_code(new_code);
$function$;

create or replace function public.get_game_source_for_owner_edit(target_game_id text, owner_code text)
returns jsonb
language sql
security invoker
set search_path = ''
as $function$
  select private.get_game_source_for_owner_edit(target_game_id, owner_code);
$function$;

create or replace function public.update_game_source_with_owner_code(target_game_id text, owner_code text, new_source text)
returns jsonb
language sql
security invoker
set search_path = ''
as $function$
  select private.update_game_source_with_owner_code(target_game_id, owner_code, new_source);
$function$;

revoke all on function private.set_game_owner_code(text) from public, anon;
revoke all on function private.get_game_source_for_owner_edit(text, text) from public, anon;
revoke all on function private.update_game_source_with_owner_code(text, text, text) from public, anon;
grant execute on function private.set_game_owner_code(text) to authenticated;
grant execute on function private.get_game_source_for_owner_edit(text, text) to authenticated;
grant execute on function private.update_game_source_with_owner_code(text, text, text) to authenticated;

revoke all on function public.set_game_owner_code(text) from public, anon;
revoke all on function public.get_game_source_for_owner_edit(text, text) from public, anon;
revoke all on function public.update_game_source_with_owner_code(text, text, text) from public, anon;
grant execute on function public.set_game_owner_code(text) to authenticated;
grant execute on function public.get_game_source_for_owner_edit(text, text) to authenticated;
grant execute on function public.update_game_source_with_owner_code(text, text, text) to authenticated;
