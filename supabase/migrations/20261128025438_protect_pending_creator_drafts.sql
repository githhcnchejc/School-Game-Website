drop policy "Creators delete their own drafts" on public.creator_game_drafts;

create policy "Creators delete drafts without pending requests"
  on public.creator_game_drafts for delete to authenticated
  using (
    creator_id = (select auth.uid())
    and not exists (
      select 1
      from public.creator_game_submissions s
      where s.draft_id = creator_game_drafts.id
        and s.status = 'pending'
    )
  );