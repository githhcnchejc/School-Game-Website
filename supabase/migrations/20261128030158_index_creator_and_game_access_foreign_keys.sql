drop policy "Admin can read creator drafts" on public.creator_game_drafts;
drop policy "Creators read their own drafts" on public.creator_game_drafts;

create policy "Creators and admin read creator drafts"
  on public.creator_game_drafts for select to authenticated
  using (
    creator_id = (select auth.uid())
    or (select auth.uid()) = '8a810190-e5e0-4c27-a4fc-d63df4ff7149'::uuid
  );

create index creator_game_submissions_creator_id_idx
  on public.creator_game_submissions (creator_id);
create index creator_game_submissions_reviewer_id_idx
  on public.creator_game_submissions (reviewer_id);
create index games_creator_id_idx
  on public.games (creator_id);
create index private_game_access_attempts_game_id_idx
  on private.game_access_attempts (game_id);
create index private_game_access_settings_updated_by_idx
  on private.game_access_settings (updated_by);