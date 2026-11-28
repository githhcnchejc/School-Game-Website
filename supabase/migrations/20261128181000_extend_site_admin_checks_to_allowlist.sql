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
