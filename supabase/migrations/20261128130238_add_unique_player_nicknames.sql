alter table public.player_profiles
  add column if not exists nickname text,
  add column if not exists nickname_changed_at timestamptz;

do $constraint$
begin
  if not exists (select 1 from pg_constraint where conrelid = 'public.player_profiles'::regclass and conname = 'player_profiles_nickname_length') then
    alter table public.player_profiles add constraint player_profiles_nickname_length
      check (nickname is null or (pg_catalog.char_length(pg_catalog.btrim(nickname)) between 2 and 20));
  end if;
end;
$constraint$;

create unique index if not exists player_profiles_nickname_ci_unique
  on public.player_profiles (pg_catalog.lower(pg_catalog.btrim(nickname)))
  where nickname is not null and pg_catalog.btrim(nickname) <> '';

create or replace function private.set_player_nickname(target_public_id bigint, new_nickname text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  caller_id uuid := (select auth.uid());
  target_user_id uuid;
  old_nickname text;
  last_changed timestamptz;
  cleaned text := pg_catalog.btrim(coalesce(new_nickname, ''));
begin
  if caller_id is null then
    raise insufficient_privilege using message = 'Sign in is required.';
  end if;
  if pg_catalog.char_length(cleaned) < 2 or pg_catalog.char_length(cleaned) > 20
     or cleaned !~ '^[[:alnum:] _-]+$' then
    return pg_catalog.jsonb_build_object('ok', false, 'error', 'Nicknames must be 2–20 characters and use only letters, numbers, spaces, underscores or hyphens.');
  end if;

  select p.user_id, p.nickname, p.nickname_changed_at
    into target_user_id, old_nickname, last_changed
  from public.player_profiles p
  where p.public_id = target_public_id
  for update;

  if not found then
    return pg_catalog.jsonb_build_object('ok', false, 'error', 'Player profile not found.');
  end if;

  if target_user_id <> caller_id and caller_id <> '8a810190-e5e0-4c27-a4fc-d63df4ff7149'::uuid then
    raise insufficient_privilege using message = 'You can only edit your own nickname.';
  end if;

  if old_nickname is not null and pg_catalog.lower(pg_catalog.btrim(old_nickname)) = pg_catalog.lower(cleaned) then
    return pg_catalog.jsonb_build_object('ok', true, 'nickname', old_nickname, 'changed_at', last_changed);
  end if;

  if target_user_id = caller_id and last_changed is not null
     and last_changed > pg_catalog.now() - interval '24 hours' then
    return pg_catalog.jsonb_build_object(
      'ok', false,
      'error', 'You can change your nickname once every 24 hours.',
      'next_change_at', last_changed + interval '24 hours'
    );
  end if;

  update public.player_profiles
    set nickname = cleaned, nickname_changed_at = pg_catalog.now()
  where public_id = target_public_id;

  return pg_catalog.jsonb_build_object(
    'ok', true, 'nickname', cleaned, 'changed_at', pg_catalog.now(),
    'next_change_at', case when target_user_id = caller_id then pg_catalog.now() + interval '24 hours' else null end
  );
exception
  when unique_violation then
    return pg_catalog.jsonb_build_object('ok', false, 'error', 'That nickname is already taken. Please choose a different one.');
end;
$function$;

revoke all on function private.set_player_nickname(bigint,text) from public, anon, authenticated;
grant execute on function private.set_player_nickname(bigint,text) to authenticated;

create or replace function public.set_player_nickname(target_public_id bigint, new_nickname text)
returns jsonb
language sql
security invoker
set search_path = ''
as $function$
  select private.set_player_nickname(target_public_id, new_nickname);
$function$;

revoke all on function public.set_player_nickname(bigint,text) from public, anon;
grant execute on function public.set_player_nickname(bigint,text) to authenticated;

create or replace function private.get_player_nicknames()
returns table(public_id bigint, nickname text)
language plpgsql
security definer
set search_path = ''
as $function$
begin
  if (select auth.uid()) is null then
    raise insufficient_privilege using message = 'Sign in is required.';
  end if;
  return query
    select p.public_id, p.nickname
    from public.player_profiles p
    where p.nickname is not null
    order by p.public_id;
end;
$function$;

revoke all on function private.get_player_nicknames() from public, anon, authenticated;
grant execute on function private.get_player_nicknames() to authenticated;

create or replace function public.get_player_nicknames()
returns table(public_id bigint, nickname text)
language sql
security invoker
set search_path = ''
as $function$
  select * from private.get_player_nicknames();
$function$;

revoke all on function public.get_player_nicknames() from public, anon;
grant execute on function public.get_player_nicknames() to authenticated;
