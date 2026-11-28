-- Extend administrator-only database operations to approved secondary site admins.
do $$
declare r record; d text;
begin
 for r in select p.oid from pg_proc p join pg_namespace n on n.oid=p.pronamespace
   where p.prokind='f' and n.nspname in ('public','private')
     and p.proname not in ('is_site_admin','admin_list_site_admins','admin_add_site_admin','admin_remove_site_admin')
     and pg_get_functiondef(p.oid) like '%8a810190-e5e0-4c27-a4fc-d63df4ff7149%'
 loop
   d:=pg_get_functiondef(r.oid);
   d:=replace(d,'(select auth.uid()) is distinct from ''8a810190-e5e0-4c27-a4fc-d63df4ff7149''::uuid','not private.is_site_admin()');
   d:=replace(d,'auth.uid() is distinct from ''8a810190-e5e0-4c27-a4fc-d63df4ff7149''::uuid','not private.is_site_admin()');
   d:=replace(d,'(select auth.uid()) = ''8a810190-e5e0-4c27-a4fc-d63df4ff7149''::uuid','private.is_site_admin()');
   d:=replace(d,'auth.uid() = ''8a810190-e5e0-4c27-a4fc-d63df4ff7149''::uuid','private.is_site_admin()');
   execute d;
 end loop;
end $$;
alter policy "Creators and admin read creator drafts" on public.creator_game_drafts using ((creator_id=(select auth.uid())) or private.is_site_admin());
alter policy "Only admin can update player save generation" on public.player_profiles using (private.is_site_admin()) with check (private.is_site_admin());
alter policy "Creators and admin read submissions" on public.creator_game_submissions using (((select auth.uid())=creator_id) or private.is_site_admin());
alter policy "Players can view own profile or admin can view all" on public.player_profiles using (((select auth.uid())=user_id) or private.is_site_admin());
alter policy "Players can register own profile or admin can register" on public.player_profiles with check (((select auth.uid())=user_id) or private.is_site_admin());
alter policy "Only admin can delete player game data" on public.player_game_data using (private.is_site_admin());

-- Handle the caller_id / player_id variants which do not match the simple
-- auth.uid() expression replacements above.
create or replace function private.set_player_nickname(target_public_id bigint, new_nickname text)
returns jsonb language plpgsql security definer set search_path=''
as $$
declare caller_id uuid := (select auth.uid()); target_user_id uuid; old_nickname text; last_changed timestamptz; cleaned text := pg_catalog.btrim(coalesce(new_nickname,''));
begin
 if caller_id is null then raise insufficient_privilege using message='Sign in is required.'; end if;
 if pg_catalog.char_length(cleaned)<2 or pg_catalog.char_length(cleaned)>20 or cleaned !~ '^[[:alnum:] _-]+$' then
  return pg_catalog.jsonb_build_object('ok',false,'error','Nicknames must be 2–20 characters and use only letters, numbers, spaces, underscores or hyphens.');
 end if;
 select p.user_id,p.nickname,p.nickname_changed_at into target_user_id,old_nickname,last_changed from public.player_profiles p where p.public_id=target_public_id for update;
 if not found then return pg_catalog.jsonb_build_object('ok',false,'error','Player profile not found.'); end if;
 if target_user_id<>caller_id and not private.is_site_admin() then raise insufficient_privilege using message='You can only edit your own nickname.'; end if;
 if old_nickname is not null and pg_catalog.lower(pg_catalog.btrim(old_nickname))=pg_catalog.lower(cleaned) then return pg_catalog.jsonb_build_object('ok',true,'nickname',old_nickname,'changed_at',last_changed); end if;
 if target_user_id=caller_id and last_changed is not null and last_changed>pg_catalog.now()-interval '24 hours' then
  return pg_catalog.jsonb_build_object('ok',false,'error','You can change your nickname once every 24 hours.','next_change_at',last_changed+interval '24 hours');
 end if;
 update public.player_profiles set nickname=cleaned,nickname_changed_at=pg_catalog.now() where public_id=target_public_id;
 return pg_catalog.jsonb_build_object('ok',true,'nickname',cleaned,'changed_at',pg_catalog.now(),'next_change_at',case when target_user_id=caller_id then pg_catalog.now()+interval '24 hours' else null end);
exception when unique_violation then return pg_catalog.jsonb_build_object('ok',false,'error','That nickname is already taken. Please choose a different one.');
end $$;

create or replace function private.get_game_source(target_game_id text, access_code text default null)
returns jsonb language plpgsql security definer set search_path=''
as $$
declare player_id uuid := (select auth.uid()); game_source text; game_published boolean; owner_id uuid;
begin
 if player_id is null then raise insufficient_privilege using message='A signed-in player is required.'; end if;
 select g.code,g.published,g.creator_id into game_source,game_published,owner_id from public.games g where g.id=target_game_id;
 if not found then return pg_catalog.jsonb_build_object('ok',false,'error','Game not found.'); end if;
 if not game_published and player_id is distinct from owner_id and not private.is_site_admin() then return pg_catalog.jsonb_build_object('ok',false,'error','Game is not published.'); end if;
 return pg_catalog.jsonb_build_object('ok',true,'code',game_source);
end $$;

create or replace function public.admin_set_site_announcement(new_message text)
returns jsonb language plpgsql security definer set search_path=''
as $$
declare caller_id uuid := (select auth.uid()); cleaned text := pg_catalog.btrim(coalesce(new_message,''));
begin
 if not private.is_site_admin() then raise insufficient_privilege using message='Administrator access required.'; end if;
 if pg_catalog.char_length(cleaned)>500 then raise check_violation using message='Announcements must be 500 characters or fewer.'; end if;
 if cleaned='' then delete from public.site_announcements where id=1; return pg_catalog.jsonb_build_object('ok',true,'message',null); end if;
 insert into public.site_announcements(id,message,updated_at,updated_by) values(1,cleaned,pg_catalog.now(),caller_id)
 on conflict(id) do update set message=excluded.message,updated_at=excluded.updated_at,updated_by=excluded.updated_by;
 return pg_catalog.jsonb_build_object('ok',true,'message',cleaned);
end $$;
