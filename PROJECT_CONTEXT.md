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
- RLS enabled.
- Authenticated players can insert and read their own profile. The designated administrator can read all profiles and register the admin profile.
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

#### `public.reset_player_game_data(target_user_id uuid)` — added 2026-11-27

- Returns an integer count of deleted save records.
- Passing a player UUID resets that player's saves; passing null resets all players' saves.
- Uses `SECURITY INVOKER`, checks `auth.uid()` against the existing designated administrator UUID, and is executable by `authenticated` only (not `anon`).
- The function's delete is additionally protected by the RLS delete policy on `player_game_data`.

The existing RLS policy results for `games` and `tab_locks` showed public read access, with game-management and lock-update operations restricted to the designated admin account. Re-check live policies before relying on this summary for a security-sensitive change.

The Supabase project also contains platform-managed schemas such as `auth`, `storage`, and `vault`. Those are not application tables and should not be modified casually.

## Completed changes

- Initial read-only inspection of the GitHub repository and website source.
- Initial read-only inspection of Supabase project status, public application tables, and public-schema RLS policies.
- Created this `PROJECT_CONTEXT.md` file to maintain project handoff notes.
- Added `public.player_profiles` and its RLS policies to support player registration and admin player listing.
- Added `public.player_game_data`, per-player RLS policies, and a supporting `game_id` index to support cloud save/load.
- Added `public.reset_player_game_data(uuid)` with an administrator-only check, invoker security, and integer deleted-row count to match the frontend RPC call.
- Verified the new tables' columns, RLS enabled state, policy definitions, reset function signature/return type/security mode/grants, and supporting index.
- No existing player save data was deleted; no test reset was executed.
- No changes were made to `index.html` in this repair.

## Known bugs and unfinished tasks

1. **End-to-end runtime testing remains:** Verify a real player can register, appear in the admin player list, save/load game progress, and that the administrator can reset one player's saves and all saves. These flows were not executed with live player/admin sessions.
2. **Existing security advisor finding:** Supabase reports `public.rls_auto_enable()` as a SECURITY DEFINER function executable by anon and authenticated. This function predates this repair and was not modified. Review its purpose and access before changing it: https://supabase.com/docs/guides/database/database-linter?lint=0028_anon_security_definer_function_executable
3. **Existing Auth security setting:** Leaked-password protection is disabled; consider enabling it in Supabase Auth settings if password-based authentication is used.
4. **Existing performance advisor findings:** Existing policies on `games` and `tab_locks` could benefit from wrapping `auth.uid()` in a scalar subquery; the games table also has multiple permissive SELECT policies. These were not modified.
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

As of 2026-11-27, the missing backend objects identified during the initial inspection have been added and structurally verified. The website code still needs end-to-end testing against the live Supabase project using a player session and the designated administrator session. No live player data was changed or reset. Next step: test registration, player listing, cloud save/load, and admin reset in the running website, then address any runtime issues discovered.
