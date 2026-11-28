# Project Context

Last updated: 2026-11-27

## Project purpose

School-Game-Website is a school-oriented website intended to let users access and run browser-based games and web content, including content hosted through GitHub Pages. The repository README describes it as "a website for users at school who have access to the site tungtung.beauty to run github pages."

## Repository and website

- GitHub repository: https://github.com/githhcnchejc/School-Game-Website
- Default branch: `main`
- Website / deployment URL: https://tungtung.beauty is referenced in the README. Its exact relationship to this repository and current deployment status have not yet been independently verified.
- Main application file: `index.html`
- Project handoff notes: `PROJECT_CONTEXT.md`

## Main application features

The application is a single-page HTML application titled **DevHub**, implemented primarily in `index.html`. Inspected features include:

- URL Runner with an embedded browser.
- Games Library and HTML game player.
- Game Manager for adding and managing games.
- Admin authentication and controls.
- Shared tab locks and timed restrictions.
- Player identities and game-save functionality.
- Sandboxed iframe for running games.
- Supabase-backed data access.

## Supabase configuration

- Supabase project name: `School-Game-Website`
- Project reference / ID: `pqlywqqkdawrpxabnfmt`
- Region: `us-west-2`
- Project status at inspection: `ACTIVE_HEALTHY`
- PostgreSQL version reported: `17.12.0.002`
- The website uses the Supabase client and a public client key in its frontend. Never put passwords, service-role keys, secret keys, or other private credentials in this file or frontend code.

### Application database structure (public schema)

#### `public.games`

- `id` — text, primary key
- `title` — text
- `image_url` — text
- `description` — text
- `code` — text
- Row Level Security (RLS): enabled

#### `public.tab_locks`

- `tab_key` — text, primary key
- `locked` — boolean
- `locked_until` — timestamp with time zone
- Row Level Security (RLS): enabled

#### `public.player_profiles` — added 2026-11-27

- `user_id` — uuid, primary key, references `auth.users(id)` with cascade delete
- `created_at` — timestamptz, non-null, defaults to `now()`
- `save_generation` — bigint, non-null, defaults to `0`; incremented whenever the admin resets a player's save data.
- RLS enabled.
- Authenticated players can insert and read their own profile. The designated administrator can read all profiles, register the admin profile, and update save generations.
- Used by player registration and admin player listing in `index.html`.

#### `public.player_game_data` — added 2026-11-27

- `user_id` — uuid, references `auth.users(id)` with cascade delete
- `game_id` — text, references `games(id)` with cascade delete
- `progress` — jsonb
- `updated_at` — timestamptz, non-null, defaults to `now()`
- Composite primary key: (`user_id`, `game_id`)
- Supporting index: `player_game_data_game_id_idx` on `game_id`
- RLS enabled. Authenticated players can select/insert/update only their own save rows. Only the designated administrator can delete save rows.
- Used by the game's `devhub:load` and save-message handlers in `index.html`.

#### `public.save_player_game_data(target_game_id text, target_progress jsonb, expected_generation bigint)` — added 2026-11-27

- Returns boolean: true when the save is accepted; false when its generation is stale because the player was reset.
- Uses `SECURITY INVOKER`, requires an authenticated player and a JSON object, and is executable by `authenticated` only (not `anon`).
- Uses transaction-scoped advisory locks so saves and resets for the same player cannot race; an all-player reset takes an exclusive global lock.
- Writes through the existing per-player RLS policies in `player_game_data`.

#### `public.reset_player_game_data(target_user_id uuid)` — added 2026-11-27; extended 2026-11-27

- Returns a bigint count of deleted records across `game_save_codes` and `player_game_data`.
- Passing a player UUID resets that player's saves; passing null resets all players' saves.
- Increments `player_profiles.save_generation` before deleting saved data, invalidating stale open-game clients.
- Uses `SECURITY INVOKER`, checks the existing designated administrator identity, and is executable by `authenticated` only (not `anon`).

The existing RLS policy results for `games` and `tab_locks` showed public read access, with game-management and lock-update operations restricted to the designated admin account. Re-check live policies before relying on this summary for a security-sensitive change.

The Supabase project also contains platform-managed schemas such as `auth`, `storage`, and `vault`. Those are not application tables and should not be modified casually.

## Completed changes

- Initial read-only inspection of the GitHub repository and website source.
- Initial read-only inspection of Supabase project status, public application tables, and public-schema RLS policies.
- Created this `PROJECT_CONTEXT.md` file to maintain project handoff notes.
- Added `public.player_profiles` and its RLS policies to support player registration and admin player listing.
- Added `public.player_game_data`, per-player RLS policies, and a supporting `game_id` index to support cloud save/load.
- Added `public.reset_player_game_data(uuid)` with administrator-only checks and invoker security; it deletes both saved game versions and player progress.
- Updated the `GTA PLAYGROUND` row (`games.id = game_neon_dodge`) directly in Supabase (`code` length 183,606 characters at final verification). The embedded game now loads progress on startup and checks for changes every 5 seconds. Admin reset restores the free-roam HUD/state without changing game design.
- GTA progress includes cash, reputation, nitro, stamina, player mode and world coordinates, vehicle, collected flamingos, waypoint, race checkpoint, and job progress.
- Updated `index.html` to return each player's save generation on load, call the generation-aware save RPC, reject stale saves, and notify an open local iframe after an admin reset. Remote open games receive a stale-generation rejection on their next changed-progress autosave and reset to defaults instead of recreating deleted data.
- Added `player_profiles.save_generation` and `public.save_player_game_data(text,jsonb,bigint)`. Both save and reset functions use transaction-scoped advisory locks to avoid save/reset races.
- Re-notified PostgREST to reload its schema cache.
- Verified the GTA embedded JavaScript parses successfully. Verified the changed host-page JavaScript parses; its embedded JSON script block was checked as JSON.
- Ran a transaction-scoped save test as an authenticated player: the RPC returned true and the inserted row was visible to that player in `player_game_data`; the transaction was rolled back afterward.
- Ran transaction-scoped reset tests for one player and all players: saves were deleted and generations advanced as expected; both test transactions were rolled back.
- Tested a stale generation: the save RPC returned false and did not create a row.
- Confirmed no temporary integration-test markers remain. No live player save rows were created or deleted by testing.
- GitHub `index.html` host-bridge change committed on `main` (commit `ae69c59d320b29fe91d659d89fa2b11ab62a577c`).

## Known bugs and unfinished tasks

1. **Live browser test remains:** The database save path and reset behavior passed transaction-scoped tests, and the embedded game code passed JavaScript syntax validation. The game has not yet been launched in a real browser/player session in this work session. The current GTA save-row count is zero because all integration test writes were rolled back. Open GTA PLAYGROUND, make a progress change, wait at least 5 seconds, then confirm a row appears in `player_game_data` for that player's UUID and game ID. Also test reload and admin reset while open.
2. **Existing security advisor finding:** Supabase reports `public.rls_auto_enable()` as a SECURITY DEFINER function executable by anon and authenticated. This function predates this repair and was not modified. Review its purpose and access before changing it: https://supabase.com/docs/guides/database/database-linter?lint=0028_anon_security_definer_function_executable
3. **Existing Auth security setting:** Leaked-password protection is disabled; consider enabling it in Supabase Auth settings if password-based authentication is used.
4. **Existing Supabase advisor findings:** Pre-existing `rls_auto_enable()` SECURITY DEFINER access, disabled leaked-password protection, anonymous-auth RLS policy notices, and duplicate/row-wise RLS policy performance notices remain. These were not changed as part of the GTA persistence task.
5. Verify the actual production website URL and deployment configuration; `https://tungtung.beauty` is mentioned in the README but its deployment relationship is not confirmed.

## Important development rules

- **Do not commit secrets.** Never include passwords, private API keys, Supabase service-role keys, access tokens, or other private credentials in source code, commits, issues, or this context file.
- Treat the Supabase frontend key as a public/anon key only; enforce access control with database grants and RLS, not by hiding frontend code.
- Inspect the current code, schema, and policies before making changes.
- Make the smallest focused change that solves the agreed task.
- Do not modify production data or schema without a clear task/authorization.
- Preserve existing application behavior unless a change is explicitly intended.
- Validate changes after making them (read back changed files; run available checks; verify database objects/policies and relevant app flows).
- Keep this file updated after every development change: record what changed, any schema changes, tests performed and their results, new bugs/tasks, and the new stopping point.
- Distinguish verified facts from assumptions; mark unknown deployment details as unverified.
- Never record real player personal data in this file.

## Where we left off

As of 2026-11-27, GTA PLAYGROUND persistence and the generation-aware host bridge are implemented in Supabase and GitHub. SQL-level save, stale-generation, per-player reset, and all-player reset tests passed inside transactions and were rolled back. No real player data was changed. Next step: launch the live website, play GTA PLAYGROUND, wait for a changed-progress autosave, verify the row in `player_game_data`, reload to confirm restore, and test admin reset while the game is open.
