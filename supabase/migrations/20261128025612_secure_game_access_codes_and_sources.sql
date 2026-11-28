create table private.game_access_settings (
  game_id text primary key references public.games(id) on delete cascade,
  enabled boolean not null default false,
  code_hash text,
  updated_at timestamptz not null default now(),
  updated_by uuid references auth.users(id) on delete set null
);

create table private.game_access_attempts (
  user_id uuid not null references auth.users(id) on delete cascade,
  game_id text not null references public.games(id) on delete cascade,
  failed_count integer not null default 0,
  window_started_at timestamptz not null default now(),
  blocked_until timestamptz,
  primary key (user_id, game_id)
);

alter table private.game_access_settings enable row level security;
alter table private.game_access_attempts enable row level security;
revoke all on table private.game_access_settings from public, anon, authenticated;
revoke all on table private.game_access_attempts from public, anon, authenticated;

revoke select on table public.games from anon, authenticated;
grant select (id, title, image_url, description, published) on public.games to anon, authenticated;

create or replace function public.get_game_access_state(target_game_id text)
returns jsonb language plpgsql security definer set search_path = ''
as $function$
declare
  owner_id uuid;
  access_enabled boolean := false;
  has_code boolean := false;
begin
  if (select auth.uid()) is null then
    raise insufficient_privilege using message = 'A signed-in player is required.';
  end if;
  select g.creator_id into owner_id from public.games g where g.id = target_game_id;
  if not found then raise no_data_found using message = 'Game not found.'; end if;
  select coalesce(s.enabled,false), s.code_hash is not null into access_enabled, has_code
  from private.game_access_settings s where s.game_id = target_game_id;
  if not found then access_enabled := false; has_code := false; end if;
  if (select auth.uid()) = '8a810190-e5e0-4c27-a4fc-d63df4ff7149'::uuid then
    return pg_catalog.jsonb_build_object('enabled',access_enabled,'has_code',has_code,'is_publisher',false);
  end if;
  return pg_catalog.jsonb_build_object(
    'enabled',access_enabled,
    'requires_code',access_enabled and (select auth.uid()) is distinct from owner_id,
    'is_publisher',(select auth.uid()) = owner_id
  );
end;
$function$;

create or replace function public.set_game_access_code(
  target_game_id text, target_enabled boolean, new_code text default null
)
returns jsonb language plpgsql security definer set search_path = ''
as $function$
declare current_hash text; next_hash text;
begin
  if (select auth.uid()) is distinct from '8a810190-e5e0-4c27-a4fc-d63df4ff7149'::uuid then
    raise insufficient_privilege using message = 'Only the designated administrator can change game access codes.';
  end if;
  if target_enabled is null then raise invalid_parameter_value using message = 'Choose whether the passcode is enabled.'; end if;
  select s.code_hash into current_hash from private.game_access_settings s where s.game_id = target_game_id for update;
  if target_enabled then
    if new_code is not null and pg_catalog.btrim(new_code) <> '' then
      if pg_catalog.char_length(new_code) < 4 or pg_catalog.char_length(new_code) > 64 then
        raise invalid_parameter_value using message = 'Passcodes must be 4 to 64 characters.';
      end if;
      next_hash := extensions.crypt(new_code, extensions.gen_salt('bf',12));
    else next_hash := current_hash;
    end if;
    if next_hash is null then raise invalid_parameter_value using message = 'Enter a new passcode before enabling protection.'; end if;
  else next_hash := current_hash;
  end if;
  insert into private.game_access_settings(game_id,enabled,code_hash,updated_at,updated_by)
  values(target_game_id,target_enabled,next_hash,pg_catalog.now(),(select auth.uid()))
  on conflict (game_id) do update set enabled=excluded.enabled,code_hash=excluded.code_hash,updated_at=excluded.updated_at,updated_by=excluded.updated_by;
  delete from private.game_access_attempts where game_id=target_game_id;
  return pg_catalog.jsonb_build_object('enabled',target_enabled,'has_code',next_hash is not null);
end;
$function$;

create or replace function public.get_game_source(target_game_id text, access_code text default null)
returns jsonb language plpgsql security definer set search_path = ''
as $function$
declare
  player_id uuid := (select auth.uid());
  game_source text;
  game_published boolean;
  owner_id uuid;
  access_enabled boolean := false;
  stored_hash text;
  blocked timestamptz;
begin
  if player_id is null then raise insufficient_privilege using message = 'A signed-in player is required.'; end if;
  select g.code,g.published,g.creator_id into game_source,game_published,owner_id
  from public.games g where g.id=target_game_id;
  if not found then return pg_catalog.jsonb_build_object('ok',false,'error','Game not found.'); end if;
  if not game_published and player_id is distinct from owner_id
     and player_id is distinct from '8a810190-e5e0-4c27-a4fc-d63df4ff7149'::uuid then
    return pg_catalog.jsonb_build_object('ok',false,'error','Game is not published.');
  end if;
  select s.enabled,s.code_hash into access_enabled,stored_hash from private.game_access_settings s where s.game_id=target_game_id;
  if not found then access_enabled:=false; stored_hash:=null; end if;

  if access_enabled and player_id is distinct from owner_id
     and player_id is distinct from '8a810190-e5e0-4c27-a4fc-d63df4ff7149'::uuid then
    select a.blocked_until into blocked from private.game_access_attempts a
    where a.user_id=player_id and a.game_id=target_game_id;
    if blocked is not null and blocked > pg_catalog.now() then
      return pg_catalog.jsonb_build_object('ok',false,'error','Too many incorrect attempts. Try again later.','blocked_until',blocked);
    end if;
    if access_code is null or pg_catalog.btrim(access_code) = '' then
      return pg_catalog.jsonb_build_object('ok',false,'requires_code',true);
    end if;
    if pg_catalog.char_length(access_code) > 64 or stored_hash is null
       or extensions.crypt(access_code,stored_hash) <> stored_hash then
      insert into private.game_access_attempts as current_attempt
        (user_id,game_id,failed_count,window_started_at,blocked_until)
      values (player_id,target_game_id,1,pg_catalog.now(),null)
      on conflict (user_id,game_id) do update
        set failed_count = case when current_attempt.window_started_at < pg_catalog.now() - interval '15 minutes' then 1 else current_attempt.failed_count + 1 end,
            window_started_at = case when current_attempt.window_started_at < pg_catalog.now() - interval '15 minutes' then pg_catalog.now() else current_attempt.window_started_at end,
            blocked_until = case when (case when current_attempt.window_started_at < pg_catalog.now() - interval '15 minutes' then 1 else current_attempt.failed_count + 1 end) >= 5
              then pg_catalog.now() + interval '15 minutes' else null end
      returning blocked_until into blocked;
      if blocked is not null and blocked > pg_catalog.now() then
        return pg_catalog.jsonb_build_object('ok',false,'error','Too many incorrect attempts. Try again later.','blocked_until',blocked);
      end if;
      return pg_catalog.jsonb_build_object('ok',false,'error','Incorrect access code.');
    end if;
    delete from private.game_access_attempts where user_id=player_id and game_id=target_game_id;
  end if;
  return pg_catalog.jsonb_build_object('ok',true,'code',game_source);
end;
$function$;

revoke all on function public.get_game_access_state(text) from public, anon;
revoke all on function public.set_game_access_code(text,boolean,text) from public, anon;
revoke all on function public.get_game_source(text,text) from public, anon;
grant execute on function public.get_game_access_state(text) to authenticated;
grant execute on function public.set_game_access_code(text,boolean,text) to authenticated;
grant execute on function public.get_game_source(text,text) to authenticated;