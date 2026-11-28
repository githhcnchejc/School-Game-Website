# Project Context

Last updated: 2026-11-27

## Project purpose

School-Game-Website is a school-oriented website intended to let users access and run browser-based games and web content, including content hosted through GitHub Pages. The repository README describes it as "a website for users at school who have access to the site tungtung.beauty to run github pages."

## Repository and website

- GitHub repository: https://github.com/githhcnchejc/School-Game-Website
- Default branch: `main`
- Website / deployment URL: https://tungtung.beauty is referenced in the README. Its exact relationship to this repository and current deployment status have not yet been independently verified.
- Current tracked files at initial inspection: `README.md`, `index.html`, and this context file.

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
- Approximate row count at inspection: 1
- Row Level Security (RLS): enabled

#### `public.tab_locks`

- `tab_key` — text, primary key
- `locked` — boolean
- `locked_until` — timestamp with time zone
- Approximate row count at inspection: 2
- Row Level Security (RLS): enabled

The inspected RLS policy results showed public read access for games and tab locks, with game-management and lock-update operations restricted to the designated admin account. Re-check the live policies before relying on this summary for a security-sensitive change.

The Supabase project also contains platform-managed schemas such as `auth`, `storage`, and `vault`. Those are not application tables and should not be modified casually.

## Completed changes

- Initial read-only inspection of the GitHub repository and website source.
- Initial read-only inspection of Supabase project status, public application tables, and public-schema RLS policies.
- Created this `PROJECT_CONTEXT.md` file to maintain project handoff notes.

No application code or database changes have been made as part of the initial inspection.

## Known bugs and unfinished tasks

1. **Player profile schema mismatch:** The inspected website code calls `public.player_profiles` for player registration/listing, but that table was not present in the inspected database table list.
2. **Player game-data reset RPC mismatch:** The website calls `public.reset_player_game_data`; the inspected database did not contain a matching `public.reset_player_game_data(uuid)` function.
3. Verify the actual production website URL and deployment configuration; `https://tungtung.beauty` is mentioned in the README but its deployment relationship is not confirmed.
4. After any eventual fixes, test player registration, player listing, saved game data, and the reset flow end-to-end, including RLS behavior.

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

As of 2026-11-27, initial access and inspection are complete. GitHub read/write permissions are available for this repository. Supabase project access and SQL write privileges were confirmed; no write test was performed.

The next planned task is to address the website/database mismatch around `player_profiles` and `reset_player_game_data`. The user asked to create this context file first. **No fixes have been started; do not begin them until the user asks.**
