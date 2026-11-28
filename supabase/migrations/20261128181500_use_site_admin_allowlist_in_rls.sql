alter policy "Creators and admin read creator drafts" on public.creator_game_drafts using ((creator_id=(select auth.uid())) or private.is_site_admin());
alter policy "Only admin can update player save generation" on public.player_profiles using (private.is_site_admin()) with check (private.is_site_admin());
alter policy "Creators and admin read submissions" on public.creator_game_submissions using (((select auth.uid())=creator_id) or private.is_site_admin());
alter policy "Players can view own profile or admin can view all" on public.player_profiles using (((select auth.uid())=user_id) or private.is_site_admin());
alter policy "Players can register own profile or admin can register" on public.player_profiles with check (((select auth.uid())=user_id) or private.is_site_admin());
alter policy "Only admin can delete player game data" on public.player_game_data using (private.is_site_admin());
