-- Bright Bee shared stats foundation. Review branch only; do not apply to production yet.
create table if not exists public.bright_bee_stats (
  user_id uuid primary key references auth.users(id) on delete cascade,
 display_name text not null default 'Bee Player' check(char_length(display_name) between 2 and 20),
  words_correct bigint not null default 0 check (words_correct >= 0),
  easy_correct bigint not null default 0 check (easy_correct >= 0),
  medium_correct bigint not null default 0 check (medium_correct >= 0),
  hard_correct bigint not null default 0 check (hard_correct >= 0),
  race_wins bigint not null default 0 check (race_wins >= 0),
  coins bigint not null default 0 check (coins >= 0),
  updated_at timestamptz not null default now()
);
create table if not exists public.bright_bee_race_results (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  wpm integer not null check (wpm between 0 and 300),
  accuracy numeric(5,2) not null check (accuracy between 0 and 100),
  words_typed integer not null check (words_typed between 0 and 10000),
  created_at timestamptz not null default now()
);
create index if not exists bright_bee_race_results_user_created_idx
  on public.bright_bee_race_results(user_id, created_at desc);
alter table public.bright_bee_stats enable row level security;
alter table public.bright_bee_race_results enable row level security;
drop policy if exists "Bright Bee stats readable for leaderboard" on public.bright_bee_stats;
create policy "Bright Bee stats readable for leaderboard" on public.bright_bee_stats
  for select to anon, authenticated using (true);
drop policy if exists "Bright Bee own race history read" on public.bright_bee_race_results;
create policy "Bright Bee own race history read" on public.bright_bee_race_results
  for select to authenticated using (auth.uid() = user_id);
-- Intentionally no client INSERT/UPDATE/DELETE policies. Score and coin changes must
-- be performed by a validated server/Edge Function, never trusted from browser input.

-- Multiplayer room/player records are ready for server-mediated matchmaking.
create table if not exists public.bright_bee_races (
 id uuid primary key default gen_random_uuid(),
 room_code text unique not null,
 host_user_id uuid not null references auth.users(id) on delete cascade,
 status text not null default 'waiting' check(status in ('waiting','countdown','running','finished')),
 phrase_index integer not null default 0,
 created_at timestamptz not null default now(),
 started_at timestamptz,
 expires_at timestamptz not null default now()+interval '10 minutes'
);
create table if not exists public.bright_bee_race_players (
 race_id uuid not null references public.bright_bee_races(id) on delete cascade,
 user_id uuid not null references auth.users(id) on delete cascade,
 display_name text not null default 'Bee Player',
 progress integer not null default 0 check(progress between 0 and 10000),
 finished_at timestamptz,
 primary key(race_id,user_id)
);
alter table public.bright_bee_races enable row level security;
alter table public.bright_bee_race_players enable row level security;
drop policy if exists "Bright Bee race read" on public.bright_bee_races;
create policy "Bright Bee race read" on public.bright_bee_races for select to authenticated using(true);
drop policy if exists "Bright Bee players read" on public.bright_bee_race_players;
create policy "Bright Bee players read" on public.bright_bee_race_players for select to authenticated using(true);
revoke insert,update,delete on public.bright_bee_races,public.bright_bee_race_players from anon,authenticated;
grant select on public.bright_bee_races,public.bright_bee_race_players to authenticated;
