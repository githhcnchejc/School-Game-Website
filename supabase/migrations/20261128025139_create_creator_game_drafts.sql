create table public.creator_game_drafts (
  id uuid primary key default gen_random_uuid(),
  creator_id uuid not null references auth.users(id) on delete cascade,
  title text not null,
  description text not null default '',
  code text not null,
  language text not null default 'html',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint creator_game_drafts_title_length check (char_length(btrim(title)) between 1 and 80),
  constraint creator_game_drafts_description_length check (char_length(description) <= 500),
  constraint creator_game_drafts_code_length check (char_length(code) between 1 and 200000),
  constraint creator_game_drafts_supported_language check (language = 'html')
);

create index creator_game_drafts_creator_updated_idx
  on public.creator_game_drafts (creator_id, updated_at desc);

alter table public.creator_game_drafts enable row level security;

grant select, insert, update, delete on public.creator_game_drafts to authenticated;

create policy "Creators read their own drafts"
  on public.creator_game_drafts for select to authenticated
  using ((select auth.uid()) = creator_id);

create policy "Admin can read creator drafts"
  on public.creator_game_drafts for select to authenticated
  using ((select auth.uid()) = '8a810190-e5e0-4c27-a4fc-d63df4ff7149'::uuid);

create policy "Creators create their own drafts"
  on public.creator_game_drafts for insert to authenticated
  with check ((select auth.uid()) = creator_id);

create policy "Creators update their own drafts"
  on public.creator_game_drafts for update to authenticated
  using ((select auth.uid()) = creator_id)
  with check ((select auth.uid()) = creator_id);

create policy "Creators delete their own drafts"
  on public.creator_game_drafts for delete to authenticated
  using ((select auth.uid()) = creator_id);