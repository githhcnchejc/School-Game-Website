create table public.game_access_settings (
  game_id text primary key references public.games(id) on delete cascade,
  enabled boolean not null default false,
  passcode_hash text not null,
  updated_at timestamptz not null default now(),
  updated_by uuid not null references auth.users(id)
);
alter table public.game_access_settings enable row level security;
revoke all on public.game_access_settings from public, anon, authenticated;

create table public.game_access_attempts (
  user_id uuid not null references auth.users(id) on delete cascade,
  game_id text not null references public.games(id) on delete cascade,
  window_started_at timestamptz not null default now(),
  failed_attempts integer not null default 0 check (failed_attempts between 0 and 5),
  primary key (user_id, game_id)
);
alter table public.game_access_attempts enable row level security;
revoke all on public.game_access_attempts from public, anon, authenticated;

create or replace function public.set_game_access_code(target_game_id text, new_passcode text, enable_access boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $function$
begin
  if (select auth.uid()) is distinct from '8a810190-e5e0-4c27-a4fc-d63df4ff7149'::uuid then
    raise insufficient_privilege using message = 'Only the designated administrator can change game access settings.';
  end if;
  if enable_access then
    if new_passcode is null or char_length(new_passcode) < 4 or char_length(new_passcode) > 32 then
      raise invalid_parameter_value using message = 'Passcodes must be 4 to 32 characters.';
    end if;
    insert into public.game_access_settings(game_id,enabled,passcode_hash,updated_at,updated_by)
    values(target_game_id,true,extensions.crypt(new_passcode,extensions.gen_salt('bf',10)),pg_catalog.now(),(select auth.uid()))
    on conflict(game_id) do update
      set enabled=true,passcode_hash=excluded.passcode_hash,updated_at=excluded.updated_at,updated_by=excluded.updated_by;
  else
    update public.game_access_settings
      set enabled=false,updated_at=pg_catalog.now(),updated_by=(select auth.uid())
      where game_id=target_game_id;
  end if;
end;
$function$;
revoke all on function public.set_game_access_code(text,text,boolean) from public, anon;
grant execute on function public.set_game_access_code(text,text,boolean) to authenticated;

create or replace function public.verify_game_access_code(target_game_id text, supplied_passcode text)
returns boolean
language plpgsql
security definer
set search_path = ''
as $function$
declare
  settings public.game_access_settings%rowtype;
  current_user uuid := (select auth.uid());
  attempt public.game_access_attempts%rowtype;
begin
  if current_user is null then
    raise insufficient_privilege using message = 'Sign in is required.';
  end if;
  if exists (select 1 from public.games g where g.id=target_game_id and g.creator_id=current_user)
    or current_user='8a810190-e5e0-4c27-a4fc-d63df4ff7149'::uuid then
    return true;
  end if;
  select * into settings from public.game_access_settings where game_id=target_game_id;
  if not found or not settings.enabled then return true; end if;
  insert into public.game_access_attempts(user_id,game_id,window_started_at,failed_attempts)
  values(current_user,target_game_id,pg_catalog.now(),0)
  on conflict(user_id,game_id) do nothing;
  select * into attempt from public.game_access_attempts
    where user_id=current_user and game_id=target_game_id for update;
  if attempt.window_started_at < pg_catalog.now() - interval '15 minutes' then
    update public.game_access_attempts set window_started_at=pg_catalog.now(),failed_attempts=0
      where user_id=current_user and game_id=target_game_id;
    attempt.failed_attempts := 0;
  end if;
  if attempt.failed_attempts >= 5 then return false; end if;
  if supplied_passcode is not null
    and extensions.crypt(supplied_passcode,settings.passcode_hash)=settings.passcode_hash then
    update public.game_access_attempts set window_started_at=pg_catalog.now(),failed_attempts=0
      where user_id=current_user and game_id=target_game_id;
    return true;
  end if;
  update public.game_access_attempts set failed_attempts=least(failed_attempts+1,5)
    where user_id=current_user and game_id=target_game_id;
  return false;
end;
$function$;
revoke all on function public.verify_game_access_code(text,text) from public, anon;
grant execute on function public.verify_game_access_code(text,text) to authenticated;

create or replace function public.get_game_access_enabled(target_game_id text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $function$
  select coalesce((select s.enabled from public.game_access_settings s where s.game_id=target_game_id),false)
$function$;
revoke all on function public.get_game_access_enabled(text) from public, anon;
grant execute on function public.get_game_access_enabled(text) to authenticated;