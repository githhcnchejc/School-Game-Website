# Project Context

Last updated: 2026-11-28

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
- Game Manager admin panel for managing per-game editing codes and removal; each game's unique editing code lets code holders update only that game's source.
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
- RLS enabled. Authenticated players can select only their own save rows. Direct authenticated INSERT/UPDATE table privileges were revoked on 2026-11-27; writes must go through the generation-aware save RPC and its private validated helper. Only the designated administrator can delete save rows.
- Used by the game's `devhub:load` and save-message handlers in `index.html`.

#### `public.save_player_game_data(target_game_id text, target_progress jsonb, expected_generation bigint)` — added 2026-11-27

- Returns boolean: true when the save is accepted; false when its generation is stale because the player was reset.
- Uses `SECURITY INVOKER`, requires an authenticated player and a JSON object, and is executable by `authenticated` only (not `anon`).
- Delegates the write to `private.save_player_game_data_generation_guard`, a non-exposed SECURITY DEFINER helper with an empty search_path, explicit identity/generation checks, and narrow EXECUTE grants. The helper is required because authenticated clients no longer have direct INSERT/UPDATE table privileges.
- Uses transaction-scoped advisory locks so saves and resets for the same player cannot race; an all-player reset takes an exclusive global lock. The helper performs the protected write under its owner privileges after validating `auth.uid()` and the expected generation.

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

1. **Historical test status (superseded by the latest handoff below):** The database save path and reset behavior passed transaction-scoped tests, and the embedded game code passed JavaScript syntax validation. The game has not yet been launched in a real browser/player session in this work session. The current GTA save-row count is zero because all integration test writes were rolled back. Open GTA PLAYGROUND, make a progress change, wait at least 5 seconds, then confirm a row appears in `player_game_data` for that player's UUID and game ID. Also test reload and admin reset while open.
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

## Previous stopping point (historical)

As of 2026-11-27, GTA PLAYGROUND persistence and the generation-aware host bridge are implemented in Supabase and GitHub. SQL-level save, stale-generation, per-player reset, and all-player reset tests passed inside transactions and were rolled back. No real player data was changed. Next step: launch the live website, play GTA PLAYGROUND, wait for a changed-progress autosave, verify the row in `player_game_data`, reload to confirm restore, and test admin reset while the game is open.

## Gameplay persistence standard — 2026-11-27

### Required workflow

- All current and future games must implement automatic cloud gameplay persistence using the existing Supabase player identity and `player_game_data` table (one row per user ID and game ID).
- Start from `templates/game-with-autosave.html`. Adapt snapshot, restore and reset to include all meaningful game-specific progress (money, inventory, location, scores, levels, achievements, collectibles, etc.). Never save credentials.
- Load using `devhub:load` before gameplay begins; restore the returned snapshot and generation. Do not overwrite cloud data if loading fails. Same-origin browser tabs share the existing player session; clearing browser storage or using another browser may create a new anonymous identity.
- Every 5 seconds, send changed JSON-object progress via `devhub:save` with requestId and the loaded generation. Use `save_player_game_data` through the host; never write directly or omit generation. Keep Force Save support (`devhub:force-save`, forceId) and report errors; acknowledge success only after the host confirms.
- Handle `devhub:reset` and stale-generation save replies by restoring game defaults and adopting the new generation. Ignore pending replies from older generations. Never retry an old snapshot after reset.
- Preserve the iframe sandbox; never send Supabase credentials into a game. Host validates message source and derives user/game ID itself. RLS must isolate players; admin reset privileges must remain restricted.
- Store game source in Supabase for both published and unpublished games; publication must not determine whether progress is saved. Preserve game IDs across edits and publication changes.
- Preserve existing gameplay and design. Before completing a game, test two distinct users, changed/unchanged autosave, reopen in a second tab, force save, private draft persistence, admin reset while open, and stale-generation rejection. Record actual results and blockers in PROJECT_CONTEXT.md.
- Never deploy, merge into a deployment branch, or change live game code/schema without explicit authorization. Use a separate development branch and obtain approval before deployment.

### Current verification and branch status

- GTA Playground already has a five-second changed-progress autosave, restore, and force-save adapter in Supabase. Four successful save requests and a persisted gameplay row were observed at 8:07 PM EST.
- Force Save toolbar was committed previously to main. On the separate `gameplay-persistence-standard` branch, the host now requires a loaded generation, removes generation-less fallback writes, and polls for administrator resets every five seconds while a game is open.
- The new branch has not been deployed. End-to-end browser restoration, isolation and open-session reset must still be verified before release. Earlier transaction tests described above are historical, not proof of the new branch's behavior.

### Latest handoff for Hunter's ChatGPT

- Work on `gameplay-persistence-standard` for further persistence development. Main contains the existing Force Save implementation; the new generation enforcement, reset polling, AGENTS.md and reusable template are on the development branch only.
- Force Save host commit: `aa5b3b39411e7120b7dde895d9c5fac069b17dbf`. Development host commit: `cfd7a67721ce1660299e4fe314189d35cebb29eb`. Template and rules are committed on the development branch.
- Do not merge or deploy without the user's permission. Do not reset real player data during tests. The next step is to test the development branch in a local preview, including two-player isolation, cross-tab restore, changed-state autosaves and reset of a disposable test player. Investigate any failure before release.
- Main documentation only is being updated for handoff; no application code is being merged by this update.


## Phase 0 review session — 2026-11-27

- Re-read all four required handoff files from `main`. Resumed Phase 0 on the existing `gameplay-persistence-standard` branch; its inspected head was `cadba4df48afcc7a40c1ca7bf1bdec640d28e20b`. No new branch was needed.
- Re-inspected the branch host bridge and `templates/game-with-autosave.html`. The game iframe retains its sandbox (scripts/forms/modals/popups/pointer-lock only); the host validates the message source and keeps Supabase session credentials outside the iframe.
- Supabase project `pqlywqqkdawrpxabnfmt` was `ACTIVE_HEALTHY`. Existing public tables include `games`, `tab_locks`, `player_profiles`, `player_game_data`, and `game_save_codes`; all five have RLS enabled. No table was created.
- Read-only policy/function/grant audit confirmed `save_player_game_data` and `reset_player_game_data` are SECURITY INVOKER and executable by `authenticated` but not `anon`. Their advisory-lock scheme serializes RPC saves with per-player resets and all-player resets.
- **Phase 0 security blocker found:** `authenticated` currently has direct INSERT and UPDATE table privileges on `public.player_game_data`, and permissive own-row RLS policies allow those operations. A client can therefore write its own row without calling `save_player_game_data` or presenting `expected_generation`. Such a direct write bypasses the generation check and does not participate in the advisory-lock protocol, so stale data could be recreated after a reset. This is an audit finding, not a change made. A safe fix needs a reviewed database permission/function design that preserves RLS and authenticated saves; no live schema or permission changes were made.
- Browser end-to-end tests were **not run**. The available environment could not clone the repository because outbound DNS/network access to GitHub was unavailable, and no interactive local browser preview was available. Static source review is not a substitute for the required player-flow tests.
- No test writes, resets, or other modifications to real player data were performed. No application code, Supabase schema, or permissions were changed. No merge or deployment was performed.
- Next: resolve the direct-write bypass with explicit approval for the necessary live Supabase permission/function change, then run Phase 0 browser tests with disposable test identities and a local preview. Keep this phase open until the tests and security review pass.


## Phase 0 security fix — 2026-11-27 (live Supabase change approved)

- User explicitly approved the narrowly scoped Supabase security change after the direct-write bypass was identified.
- Applied Supabase migration `route_player_game_saves_through_generation_guard` to project `pqlywqqkdawrpxabnfmt`.
- Revoked table-level `INSERT` and `UPDATE` privileges on `public.player_game_data` from `authenticated`. Player reads remain available; existing delete access/policies were not changed.
- Added a non-exposed `private` schema and `private.save_player_game_data_generation_guard(text,jsonb,bigint)`, a SECURITY DEFINER helper with an empty search_path and fully qualified object references. It validates `auth.uid()`, requires a non-null expected generation and JSON object, uses the existing advisory-lock protocol, checks the player's current generation, and only then writes the player's own row.
- Kept the public RPC signature `public.save_player_game_data(text,jsonb,bigint)` and its SECURITY INVOKER mode; it delegates to the private helper. Authenticated users can execute the public RPC and the helper; anon cannot use the private schema or execute the helper.
- Post-change catalog checks verified: authenticated INSERT=false, UPDATE=false, SELECT=true; authenticated can execute the public save RPC; anon cannot use schema `private` or execute the private helper. Supabase security advisors did not report the new helper; they still report the pre-existing `public.rls_auto_enable()` SECURITY DEFINER function as executable by anon/authenticated, plus existing anonymous-policy and Auth password-protection notices.
- Safe integration testing was limited: a transaction-scoped call with a fabricated UUID failed because it is not present in `auth.users`; no synthetic auth user was created. Calling the RPC with the configured admin UUID also found no `player_profiles` row. Therefore the successful save path under an authenticated identity has **not** been end-to-end re-tested after this change. No player progress rows were inserted, updated, deleted, or reset during verification.
- The Supabase migration is applied live with the user's approval. The matching migration file was added to `gameplay-persistence-standard` in commit `fb563dbd5d2accac248cfe65d796ff67c310c127` and read back for verification.
- Browser tests remain unrun. No app code was changed, no branch was merged, and no website deployment was made. Phase 0 remains open pending disposable-auth integration tests and the browser test matrix.


## Phase 0 migration file synchronization — 2026-11-27

- Added the exact SQL migration already applied with user approval to the existing `gameplay-persistence-standard` branch at `supabase/migrations/20261128013628_route_player_game_saves_through_generation_guard.sql`.
- Branch commit: `fb563dbd5d2accac248cfe65d796ff67c310c127`. Read the committed file back from GitHub and confirmed its contents match the applied migration SQL recorded above.
- The repository had no existing `supabase/` migration directory, so this establishes the migration path without changing application code. No Supabase change was applied in this session.
- No integration/browser tests were run. A disposable authenticated identity is still needed to safely verify a successful save, stale-generation rejection, and reset race after the live permission change. Do not create test identities or modify live data without separate approval.
- No real player data was touched. No merge or deployment was performed. Phase 0 remains open.

## Thumbnail upload — 2026-11-27
Implemented on `thumbnail-upload` branch (index.html commit 02089c73348eb3cde2ab2930f3b0c6f5be0cc26f). Admin game editor supports JPG/PNG/WebP selection, local preview, resize and upload on game save; URL input remains. Storage setup and tests are in THUMBNAIL_UPLOAD_SETUP.md on that branch. Public artwork only, including draft thumbnails. No live bucket or policy created, browser tests pending; do not merge or deploy until approved. Integrate with other approved branch changes without overwriting them.

## Thumbnail upload follow-up
Thumbnail editor changes copied to main (bf6e4cf1a5cddd82ee0eaffa611da8ae9d8f719c). Supabase game-thumbnails bucket created: public artwork, WebP only, 2 MB limit, designated admin-only INSERT policy. Browser upload still requires verification. Existing thumbnail URL option retained. User prefers main rather than new branches; no unrelated gameplay changes merged. GitHub Pages may automatically publish main; actual deployment status not verified.


## 15-digit public account IDs — 2026-11-27

- Live migration: `20261128024629_add_unique_15_digit_player_ids` on Supabase project `pqlywqqkdawrpxabnfmt`; matching SQL is committed at `supabase/migrations/20261128024629_add_unique_15_digit_player_ids.sql`.
- `public.player_profiles.public_id` is a database-generated `bigint` identity constrained to the inclusive 15-digit range 100000000000000–999999999999999 and protected by a unique constraint.
- Existing Supabase Auth UUIDs remain the actual authentication and foreign-key identities. The public 15-digit ID is a stable display/reference ID only; it is not a password or login credential.
- Existing four player profiles were backfilled automatically by the identity column. Verification returned 4 profiles, 4 distinct IDs and 4 IDs with exactly 15 digits.
- A private SECURITY DEFINER trigger function with an empty search_path creates a profile for every future `auth.users` insert. Direct EXECUTE is revoked from PUBLIC, anon and authenticated; privilege checks confirmed anon/authenticated cannot execute it.
- The Games header now displays the current player's 15-digit ID with a Copy ID action. Admin User Data displays public IDs and resolves the selected public ID to its internal UUID before calling the existing reset RPC.
- No Auth users were created for testing. No player progress, game rows, existing Auth UUIDs or save generations were changed. Browser, clipboard, mobile and real signup-trigger execution tests remain pending.
- The project still uses Supabase anonymous sign-in persisted in the browser; it does not yet provide email/password account registration or cross-device account recovery. Clearing browser storage or using another browser may create a different anonymous Auth identity.


## Game Creator drafts — Phase 5, 2026-11-27

- Live migration: `20261128025139_create_creator_game_drafts`; matching SQL is committed at `supabase/migrations/20261128025139_create_creator_game_drafts.sql`.
- New table `public.creator_game_drafts`: UUID draft ID, owner `creator_id` FK to `auth.users`, title, description, source code, language, created_at and updated_at. Checks enforce title 1–80 chars, description <=500 chars, source 1–200,000 chars, and currently supported language `html`.
- RLS enabled. Authenticated creator can read/insert/update/delete only rows with `creator_id = auth.uid()`; designated admin can read all drafts. Authenticated table grants are explicit because the Data API no longer exposes newly created public tables without explicit grants. No anon table grants.
- Frontend: always-visible Game Creator tab; create/edit/delete own drafts; title and description fields; HTML upload; source editor; save to Supabase; preview via an iframe sandboxed with `allow-scripts` only. No same-origin access, parent access, or site credentials are provided to preview code.
- Supported format is a single HTML document with embedded CSS and JavaScript (200 KB maximum). Python, Java, C++ and other runtimes are not supported yet. The Request to Publish button is deliberately disabled until Phase 6.
- The creator editor currently displays only the signed-in creator's drafts, even though the database permits the designated admin to read all drafts for moderation.
- Verification: a rolled-back SQL transaction impersonating two existing user identities and the admin confirmed owner visibility, admin visibility, and denial of another user's read/update. Application inline JavaScript syntax passed. No user accounts, real drafts, game rows or player save data were created, modified or deleted for tests.
- Browser, mobile, real Data API round-trip and gameplay-save integration tests remain pending. Existing app identity remains anonymous Supabase Auth persisted per browser; it is not a recoverable cross-device email/password account.


## Creator publishing and game access — 2026-11-27

- Publishing migration: `20261128025336_add_creator_game_publishing_review`. Adds immutable submission snapshots and revision tracking, creator/admin read RLS, creator-only submit/cancel, one pending request per draft, and an admin-only moderation RPC. Approval upserts the exact snapshot into `public.games` with `creator_id`; rejection requires a reason.
- Initial access migration: `20261128025551_add_secure_game_passcodes`, followed by `20261128025612_secure_game_access_codes_and_sources` and cleanup `20261128025940_remove_legacy_public_game_access`. Adds private `game_access_settings` and `game_access_attempts` tables with RLS and no client table grants. Passcodes are stored as bcrypt hashes using pgcrypto; no raw code or hash is returned to clients. Admin-only RPC sets/replaces/disables; verification RPC is authenticated, rate-limited to five failures per user/game per 15 minutes, and exempts the publisher/admin server-side.
- Frontend: creator can submit a saved draft, see pending/approved/rejected status and review note, and cancel pending requests. Admin Game Manager includes Creator Requests review queue with sandboxed preview, creator public ID, version/date, Accept & Publish, and Decline with required note. Each game card has a Code button; Admin Game Manager has per-game Access Code controls.
- Published source changes only after a new submitted snapshot is approved. The creator can continue editing their draft; submitted snapshots remain unchanged.
- Test results: rolled-back SQL transaction passed for submission visibility isolation, admin queue visibility, snapshot approval, wrong/correct passcode, publisher bypass and disabled-code behavior. No persistent test data created. Application JavaScript syntax check passed for executable inline scripts.
- Pending: browser/mobile UI and real Data API round-trip tests; Phase 0 cloud-save release gate. There is no in-app user code-request/distribution queue yet. Other languages beyond one HTML file with embedded CSS/JS are not supported.
- Account identity remains Supabase anonymous sign-in stored per browser profile. The 15-digit public ID is unique, but is not yet a recoverable email/password account or cross-device login.


## Secure game source access follow-up — 2026-11-27

- Migrations `20261128025612_secure_game_access_codes_and_sources` and `20261128025940_remove_legacy_public_game_access` are applied; matching SQL files are committed.
- `public.games` exposes metadata only to anon/authenticated. The `code` column has no SELECT grant for those roles. Source retrieval is through authenticated `get_game_source(game_id, access_code)`, which checks published status, access setting, failed-attempt block, and publisher/admin exemption before returning source.
- Current frontend uses `get_game_access_state`, `get_game_source`, and `set_game_access_code(game_id, enabled, new_code)`. Legacy public access tables/functions from the initial implementation were empty and have been dropped.
- Access settings and rate-limit rows are private-schema tables with RLS enabled and no client grants. Admin access-code settings are bcrypt hashes, never returned to the browser. Five failed attempts block access for 15 minutes.
- Rolled-back SQL test passed for protected source access, incorrect/correct passcode, publisher bypass and source withholding. Column privilege query confirmed no SELECT on `games.code` for anon/authenticated. No persistent test records were written.


## Private-schema privileged workflow hardening — 2026-11-27

- Migration `20261128030004_move_privileged_game_workflows_to_private` applied and committed.
- Sensitive SECURITY DEFINER implementations now reside in `private`: `get_game_access_state`, `set_game_access_code`, `get_game_source`, and `moderate_creator_submission`. Authenticated clients call narrow public SECURITY INVOKER wrappers; anon has no execute permission.
- Post-migration rolled-back integration test passed for creator submit/admin approval, access-state reporting, correct code source retrieval, publisher bypass and non-admin denial for access-setting changes. No persistent records were created.


## Final creator/publishing/access validation — 2026-11-27

- Applied migration `20261128030158_index_creator_and_game_access_foreign_keys`; matching SQL committed. Consolidated creator draft SELECT policy and indexed new foreign keys for submissions, game ownership, and private access records.
- Post-index performance advisor no longer flags unindexed foreign keys in new feature tables. It still reports pre-existing policy tuning and unused-index informational findings (the new tables have no real rows yet); these unrelated policies were left untouched.
- Final counts were zero creator drafts, zero submissions, zero access settings and zero failed-attempt rows; the pre-existing game count (1) and player save count (1) were unchanged.
- Verified anon/authenticated have no SELECT privilege on `public.games.code`; authenticated metadata SELECT and gated source RPC are allowed. Public API wrappers are SECURITY INVOKER; SECURITY DEFINER implementations are in the non-exposed `private` schema.
- Browser/mobile and live Data API round-trip tests remain outstanding; no test accounts or persistent test rows were created.

## Creator, publishing, passcode final verification — 2026-11-27

- Re-audited the current main application and live Supabase schema after the Creator/Publishing/Access Code implementation.
- Fixed one source-integrity issue in index.html: the player now always uses the source returned by the server-side get_game_source access check. A locally cached game snapshot can no longer overwrite the gated source after access verification. Commit: a0ef7bac9bab578a5dbb44b0d67ccc0a725aa021.
- Re-ran syntax validation: all three executable inline JavaScript blocks parsed; both embedded JSON data blocks parsed. Required Creator, review queue, game player and account-ID UI elements were present.
- Re-ran a rollback-only SQL integration test using existing accounts: creator draft and immutable submission; post-submit draft edit; creator cancellation; resubmission; admin queue read and approval; missing/wrong code challenge; correct code source retrieval; publisher bypass; admin disable; and access after disable. All assertions passed. Transaction rolled back; no test draft, submission, game or access row persisted.
- Live account/source audit: 4 player profiles, 4 distinct public IDs, all within the 15-digit range. Anon/authenticated cannot SELECT public.games.code; anon cannot execute the gated source RPC; authenticated can call the gated RPC.
- Final row counts: 1 existing game, 1 existing player save, 4 profiles, and 0 creator drafts, submissions, passcode settings or failed-attempt rows. Existing game and player-save counts remained unchanged.
- Browser/mobile UI and real browser Data API round-trips remain unverified because no interactive browser was available. No claim of end-to-end browser verification or deployment completion is made.

## Creator testing separation — 2026-11-27

- Added a dedicated Game Testing page and navigation tab for private creator-draft testing. The Creator editor no longer embeds the game preview beside the existing Games Library workflow; Preview Game opens the isolated testing page instead.
- Saved creator drafts appear in the private testing picker and each draft has a Test action. Unsaved editor code can also be tested without saving or publishing it.
- The public Games Library renderer remains based on the existing shared games collection and does not read creator draft records. Draft test builds are not inserted into the public game grid.
- Frontend validation: all inline JavaScript and embedded JSON blocks parse; the new page/controls have unique IDs. Existing pre-existing duplicate id "c" remains unchanged.
- Browser/mobile visual regression testing is still outstanding.


## Creator save-compatibility review handoff — 2026-11-27

- Added a **Copy Code for Save Review** button beside the Creator preview action. It copies the complete current HTML source (within the existing 200 KB limit) using the Clipboard API with a fallback; errors are reported in the Creator status area.
- Publishing remains unchanged: the existing submit RPC snapshots the complete source code into the admin Creator Requests review queue. No save checkbox or new database field was added.
- The website cannot automatically transmit private game source into a ChatGPT conversation. The creator must paste the copied code into ChatGPT for a manual YES/NO compatibility assessment.
- Compatibility must be checked against `templates/game-with-autosave.html`: `devhub:load`, generation-aware `devhub:save`, force-save, reset/stale-generation handling and a JSON snapshot of all meaningful individual progress. Local storage alone is not cloud-save compatibility. Co-op/shared progress needs a separate intentional sharing design.
- Validation: read-back confirms the button/handler exist and publishing still snapshots code. Browser clipboard interaction remains untested; Phase 0 browser round-trip release gate remains open.


## Game Creator removal — 2026-11-27

- Removed the Game Creator and Game Testing navigation tabs and page sections from the website frontend.
- Removed the Creator Requests admin queue UI and its creator draft/submission client workflows, including code-copy review handoff. Existing Game Library, Game Manager, published game access controls, player identity and player save bridge were retained.
- No Supabase tables, migrations, published games, player saves, profiles or other database records were deleted or modified. The previously deployed creator draft/submission schema and data are now unused by this frontend; any later database cleanup must be a separate, explicitly reviewed migration.
- Read-back validation: all remaining inline JavaScript and embedded JSON blocks parse; Creator/Testing UI and client-workflow identifiers no longer appear. Browser visual regression remains untested.


## Shared Owner Code game editing — 2026-11-27

- Added the **Edit Code** action beside Play Now. It opens a separate Owner Code prompt and source editor; it no longer launches the game.
- Added per-game **Set Edit Code** controls to the admin Game Access panel. Only the designated administrator can set, replace, or disable an individual game's editing code. Codes must be 8–64 characters and duplicate values across games are rejected.
- Anyone with a game's unique editing code and a signed-in player session can load and replace only that game's source. The editor changes only `games.code`; it preserves the game ID, title, description, publication state, and player save rows. Existing player **Game Save Code** and per-game **Access Code** flows remain separate.
- Live migrations `20261128040502_add_per_game_owner_edit_codes` and `20261128040605_remove_shared_global_owner_code` add private bcrypt-hash storage, per-user/per-game failed-attempt tracking, admin-only code management, and remove the obsolete global Owner Code system. Five incorrect attempts per user/game within 15 minutes trigger a 15-minute lockout. Private tables have no client grants.
- Verification: rollback-only SQL tests set distinct codes on two temporary games, confirmed each code unlocks only its own game, confirmed cross-game source updates are rejected, confirmed duplicate codes are rejected, and confirmed the matching code can update source. All test rows and updates were rolled back; no real game or player data was changed.
- Frontend change committed on `main`. Browser/mobile interaction, full browser JavaScript validation, actual user-session UI round trips, and deployed-site behavior remain unverified.


## Game Save menu restore-cache fix — 2026-11-27

- Fixed a JavaScript ReferenceError in the save/restore flow: `localRestores` was referenced by game opening, cloud save-code restore, game-source editing, and admin reset paths but was never declared.
- Added one page-lifetime `Map` alongside the active game state. It is initialized before those handlers execute; this preserves the intended temporary restored-snapshot behavior without changing cloud save records or player data.
- Validation: both executable inline JavaScript blocks in `index.html` compile; read-back confirms the Map declaration and all six references. Browser interaction through opening the save menu, restoring, closing, and re-opening remains unverified. Commit: `ee6d5cfee35c2bb901c35a874dce82180df41145`.


## Follow-up fix — local restore cache scope — 2026-11-27

- The user reported that the Edit Code modal still displayed `Can't find variable: localRestores` when saving. The prior fix declared a lexical `const`, but the live error demonstrated that the editor save handler could not reliably resolve that binding in the served page.
- Changed every local restore cache access to `window.localRestores` and initialize it as `window.localRestores = window.localRestores || new Map();` in the main application script. This gives the editor save handler and game restore/open flows one explicit shared page-level cache.
- Commit: `9c7169fc4324a9caec51ae3cb684f3ce187243c9`.
- Read-back verification: one initializer and all seven references use `window.localRestores`; all three inline JavaScript blocks passed syntax compilation. No database, published game source, metadata, or player save records were changed.
- Still unverified: real Safari/mobile Edit Code save roundtrip and whether the currently served site has refreshed to this commit. Ask the user to reload the site before retesting; do not claim the browser flow is confirmed.


## Game last-updated display — 2026-11-27

- Added `public.games.source_updated_at` (`timestamptz`, non-null, default `now()`). A private-schema trigger updates it with `clock_timestamp()` whenever `games.code` actually changes, including code-gated per-game edits. No client write privileges or new public RPCs were added.
- Games Library cards display `Last updated: <localized date/time>` immediately above Play Now. The library fetch includes `source_updated_at` and maps it into each card model.
- Migrations applied to Supabase project `pqlywqqkdawrpxabnfmt`: `20261128041456_add_game_source_last_updated_timestamp` and `20261128041533_use_wall_clock_for_game_source_updates`. Matching SQL files are in `supabase/migrations/`.
- Validation: read-back confirmed frontend timestamp mapping, both REST select paths, and label rendering. All three inline JavaScript blocks passed syntax compilation. A synthetic game row was inserted, its source updated, the trigger's timestamp advancement asserted, and the synthetic row deleted; no real game or player save data was changed.
- Existing games receive a baseline timestamp when the column is introduced; historical edit times were not previously stored, so that baseline is not a recoverable historical edit date. Future source edits are tracked accurately.
- Browser/mobile visual verification and live-site deployment status remain unverified.


## Shared game library connection fix — 2026-11-27

- The user reported the Games Library remained on “Connecting to the shared game library…”. Inspection found `public.games` had an RLS policy allowing published-game reads but neither `anon` nor `authenticated` had the required SQL `SELECT` table privilege. RLS policies do not grant table privileges, so the frontend GET could be denied and the UI only logged the failure, leaving the connecting message visible.
- Applied migration `20261128041830_grant_public_read_access_to_games`: `GRANT SELECT ON public.games TO anon, authenticated`. Existing RLS still limits non-admin reads to rows where `published = true`; admin management policy remains separate.
- Added visible library-load error text and a Try Again button instead of leaving users on an indefinite connecting message. Admin manager now also shows the load error.
- Commits: migration file `269d85d7d6513791a9fa09d05bb8400bf7f9cfb5`; frontend `f0e0ccd5c8344ee559b5066b2803d27f132013f1`.
- Verification: `has_table_privilege` now returns true for SELECT for both roles; migration appears in Supabase history; all three inline JS blocks compile. Live mobile/browser fetch and visual behavior are not yet independently verified.


## Per-game announcements — 2026-11-27

- Added `public.games.game_announcement` (`text`, default empty, maximum 500 characters) for optional announcements stored separately per game.
- The per-game Edit Code screen now loads and edits the announcement alongside that game's source. Saving uses the authenticated `update_game_content_with_owner_code` RPC, which verifies the same per-game editing code and updates only that game's `code` and `game_announcement` in one transaction. Existing game IDs, publication metadata and player save rows are unchanged.
- The Games Library displays a non-empty announcement above its game's thumbnail. Empty announcements are hidden. After save, the current page updates its card immediately; other open library pages refresh through the existing 15-second shared-library polling.
- Supabase migration `20261128042234_add_per_game_announcements` applied; matching migration SQL committed at `supabase/migrations/20261128042234_add_per_game_announcements.sql` (commit `18da4bc53c674cadfa2cc6fed88d300db8521471`). Frontend commit `8151bc4fc76c8a772c31f7945023f824fa8ecc12`.
- Verification: inline scripts compile; the migration adds the announcement length constraint; transaction-scoped synthetic-row write/read test passed and rolled back. Confirmed authenticated can execute the public update RPC, anon cannot, and authenticated can execute its private helper. No real game/player save data was changed.
- Browser/mobile editing and cross-device refresh still need visual verification.


## Player settings and unique nicknames — 2026-11-28

- Added a Settings menu at the left side of the top navigation with Profile and (only while admin is unlocked) Other Profiles.
- `public.player_profiles` now includes nullable `nickname` and `nickname_changed_at`. Nicknames are trimmed, 2–20 characters, and limited to letters, numbers, spaces, underscores and hyphens. A unique index on `lower(btrim(nickname))` makes names globally unique regardless of capitalization or surrounding spaces.
- Players can set/change their own nickname once per 24 hours; the server checks the timestamp and returns the next eligible time. The designated admin can change other players' nicknames from Settings → Other Profiles. The admin's own nickname remains subject to the normal cooldown.
- Changes use `public.set_player_nickname` (SECURITY INVOKER) and a narrowly granted private SECURITY DEFINER helper that verifies `auth.uid()`, profile ownership or the fixed admin UID, validates nickname format, and catches unique-name conflicts. Public nickname display data is returned through a safe authenticated RPC exposing only `public_id` and `nickname`.
- Applied Supabase migration `20261128130238_add_unique_player_nicknames`; matching idempotent migration file: `supabase/migrations/20261128130238_add_unique_player_nicknames.sql` (commit `61ea3f2d7e423ed18c1b29f03a524edc80963314`; old provisional filename removed in commit `15ef7e0f3653be8b20244313ee58c2c12cf46ba4`). Frontend commits: settings/profile screens `72fd1bcbce0584fe6a6cb61b8c98cc9ade1ed308`; profile logic `1caaffc55408f4ac640a04dc14c7d8bf7b606e3b`.
- Verification: all three inline scripts compile; authenticated can execute nickname RPCs while anon cannot; public nickname listing is SECURITY INVOKER and its private helper is restricted; rollback-only admin RPC test confirmed first nickname change succeeds and immediate second change is blocked for 24 hours; transaction rolled back and no profile was left with a nickname. Case-insensitive uniqueness index was tested with a temporary table and duplicate insertion was rejected. Security advisor no longer flags the nickname-list RPC as exposed SECURITY DEFINER.
- Mobile/desktop visual interaction testing remains pending.


## Gunfire Slayers — 2026-11-28

- Added published game `game_gunfire_slayers` titled **GUNFIRE SLAYERS** to `public.games`.
- Source backup: `games/gunfire-slayers.html` on `main`; live game source is stored in the existing `public.games.code` field.
- Original neon-arena arcade shooter with computer-controlled training bots, timed survival matches, rounds, shield, elimination streaks, keyboard/mouse controls and mobile touch controls. It uses fictional energy projectiles and stylized bots.
- Added career stats persisted through the existing `devhub:load` / `devhub:save` host bridge and `player_game_data`: total eliminations, match outcomes, defeats, accuracy inputs, playtime, best streak and best round.
- Settings board: horizontal and vertical pointer sensitivity (moderate 1.0x default), smart aim assist toggle (OFF default). Settings persist in the player's game snapshot.
- Game ID is stable and unique. Published immediately. No new schema, policies, RPCs, or player data resets were required.
- Validation: JavaScript inline script parsed with `new Function`; database readback confirmed the published game row and source length. Desktop/mobile browser playthrough, cloud-save roundtrip, touch controls and live deployment are not yet visually verified. This is a single-player bot game, not online multiplayer.

- Balance fix after mobile screenshot: opening match now starts with two slower bots, additional bot spawns are delayed, enemy shots have a five-second opening grace period, longer firing intervals, slower projectiles and reduced damage. Mobile FIRE button repeats while held.
- Fix commit `208a7e3ac1740536fc90bcfd4de11f09e6135d95`; JavaScript syntax and published database source readback passed. Real-device playtesting remains pending.

- Gunfire Slayers overlay bug fix: `.overlay[hidden]{display:none!important}` ensures hidden menu/settings/stats/result overlays are removed from layout and cannot stack over visible screens. Fix committed `251b7cf0f6adb9669e161bcd58e15c74da24a6eb`; published game source updated in Supabase; JS syntax passed. Browser tap verification pending.


## Gunfire Slayers — first-person rebuild (2026-11-28)

- Replaced the top-down arena with a first-person ray-cast 3D-style sci-fi arena. The scene includes perspective walls/floor, depth-tested training-bot billboards, a first-person energy-pulse device model, crosshair, HUD and firing feedback.
- Controls: desktop WASD/arrow movement, pointer-lock mouse look, click/Space firing; mobile movement stick, look stick and hold-to-fire PULSE button.
- Kept the stable game ID `game_gunfire_slayers`, existing player cloud-save bridge (`devhub:load/save/reset/force-save`), career-stat schema and sensitivity/aim-assist preferences. No DB schema or player data was changed.
- Weapons remain fictional sci-fi energy equipment rather than real-world firearm replicas.
- Source commit `4b9239690353684c32c2c6f546505368c325394b`; published Supabase row readback confirmed `published=true` and updated source length 20,617 bytes. Inline JavaScript syntax check passed.
- Not yet verified: real browser playthrough, pointer-lock behavior, iOS touch feel, visual quality at multiple screen sizes, cloud save roundtrip and deployment/cache refresh. This remains a single-player bot game.


## Gunfire Slayers availability hotfix — 2026-11-28
- User reported the first-person rebuild had largely nonresponsive buttons. Inspection found the Play button was disabled when the cloud-save handshake timed out or failed, making gameplay unavailable whenever the save service did not respond.
- Hotfix: cloud-save failure now leaves Play enabled and permits a local-only match; save attempts are blocked and Force Save reports that cloud save is unavailable. Automatic load retries stop after local play begins, avoiding overwriting the in-session career stats with a later cloud restore.
- Commit `adfb2652f01f5cf443a1bb72a11f83c31a97abec`; inline JS syntax check passed; Supabase readback confirmed the published `game_gunfire_slayers` source is 20,903 characters.
- This is a resilience fix, not proof that the cloud-save handshake is healthy. Real browser/iPhone button testing and save roundtrip remain unverified. Local-only match progress is not persisted across reloads.


## Player account sign-in request — 2026-11-28

- Requested behavior: username 3–15 characters, numeric password/passcode 5–15 digits, Sign In and Sign Out, and cross-device access to the same account and saves.
- Existing implementation uses anonymous Supabase Auth users and browser-local refresh tokens. Without a persistent credential, another device creates a different anonymous user ID.
- A safe implementation must claim/upgrade the existing anonymous Auth user in place, retaining its UUID so `player_profiles` and `player_game_data` remain attached. Do not copy, delete, or reset player save rows as part of account migration.
- Server-side claim-function source was committed at `supabase/functions/claim-player-account/index.ts` (commit `e9d36c08f437c10aa1920d665c77ef926a8c3e31`), but deployment was blocked. The function is not active; `index.html` has not been changed for account UI. No live Auth settings or database schema were changed.
- Next: deploy the claim function through an approved path; then implement and test username/passcode registration, sign-in, sign-out, and cross-device save continuity. The 5-digit numeric minimum is weak; encourage 8–15 digits.


## Shared player accounts — 2026-11-28

- Added private player_shared_accounts and player_account_members tables. Passwords are bcrypt hashes in the non-exposed private schema; direct table privileges are revoked and RLS is enabled.
- Added authenticated RPCs to create/update a shared account, join an existing account after password verification, leave a shared account, read account display state, and load game progress.
- Updated generation-aware saves to resolve the authenticated member to the shared save-owner UUID. The browser now uses the load RPC for progress and generation, and the Profile modal exposes create/join and leave controls.
- Existing anonymous auth UUIDs and player profiles remain in place. Leaving a shared account returns that browser identity to its own saves; no player save rows were migrated or deleted.
- Admin reset resolves a selected member to the shared owner and keeps the existing advisory-lock/generation reset model.
- Validation: username 3–15 characters (letters, digits, underscore, hyphen); password 5–15 digits. Failed attempts are throttled per username after five incorrect attempts for 15 minutes.
- Verification: migrations applied; catalog checks confirmed both private tables have RLS, neither anon nor authenticated can directly read password hashes, bcrypt verification works, five public RPCs exist, and the save helper uses the shared-owner resolver. Static frontend checks confirmed account controls/RPC wiring and that old direct progress SELECTs were removed.
- Not verified: real registration/join/leave across two browsers, gameplay save/load with two users, nickname changes in browser, admin reset with shared members, mobile layout, or full browser JavaScript execution. No test accounts or player save data were created, modified or deleted. GitHub Pages deployment/browser behavior is not confirmed.
- Security caveat: numeric passwords are guessable, especially at the 5-digit minimum. Use 12–15 digits where possible. There is no password recovery flow.

- Follow-up: owner nickname changes also rename the shared account username through an owner-only RPC. Admin resets of a shared member now reset the shared owner’s saves while preserving the member’s separate personal saves.


## Game editing-code flow — 2026-11-28

- Removed the separate per-game **Access Code** feature from the admin manager and player launch flow. Playing a published game no longer asks for an access code.
- Retained **Set Edit Code** as the only per-game code control. A player can use the **Edit Code** button on a game card, enter that game's editing code, and edit its source.
- Restored a distinct administrator **Edit** button on game cards while the Admin Panel is unlocked. It loads the source directly through an administrator-only RPC and saves through a separate administrator-only RPC; both verify the designated admin UUID server-side.
- Existing game access-code records, if any, are now ignored by game launch. The old private access-code tables/functions were left in place but are no longer used by the frontend or game-source read path. No player save rows were changed.
- Verification: both Supabase migrations applied. Catalog checks confirmed the admin public RPCs are executable only by authenticated users, their private helpers are not directly executable by anon/authenticated, and the general game-source helper remains authenticated-only. Static frontend checks confirmed there is no Access Code button or launch prompt, Set Edit Code and player Edit Code remain, and the admin Edit button calls the new admin RPCs. GitHub Pages build #210 completed successfully. No real browser edit/play test has been performed.

## User Data account and presence indicators — 2026-11-28

- User Data displays Signed in / Signed out beside each public player ID.
- Shared-account members show the number of Auth identities connected to the shared save owner (for example, “2 shared account connections”). This counts linked browser/device identities, not tabs.
- The website sends an authenticated presence heartbeat every 30 seconds. User Data marks a player “Viewing website now” when their heartbeat is newer than 90 seconds; otherwise it displays “Not viewing website”. The list refreshes every 15 seconds while the panel is open.
- Presence is stored in private.player_presence, with RLS enabled and direct table access revoked. public.admin_list_player_status() verifies the designated administrator UUID before returning status; public.heartbeat_player_presence() derives the caller from auth.uid().
- Migration add_user_presence_and_admin_account_status applied. SQL invocation under the admin identity returned the expected status shape for all six existing profiles; no profile or player save rows were changed. Function grants verified: anon cannot execute either RPC; authenticated can invoke them, with admin authorization enforced inside the list RPC.
- Not browser-tested: heartbeat behavior across multiple browsers/devices, stale/offline transitions, live panel refresh, and mobile layout.


## User Data display-name correction — 2026-11-28

- Corrected the admin status RPC to include a display name. Shared-account members show the shared account username; other signed-in identities show their profile nickname when set.
- The User Data panel now renders “Signed in as [name]” when a display name exists, followed by the shared-account connection count when the player belongs to a shared account. Signed-out players remain labeled Signed out.
- Migration add_player_name_to_admin_status applied. The RPC continues to verify the designated admin UUID and does not expose credentials or private membership data.
- Browser rendering has not yet been tested. Existing player profiles, account mappings, and game-save rows were not modified.


## Site-wide live announcements — 2026-11-28

- Added Admin Panel → Game Manager → Announcements tab with a 500-character message composer, Send to Everyone, and Clear Announcement actions.
- A persistent large announcement banner renders immediately below the site header on every page. It is populated on page load and updates in open tabs through Supabase Realtime Postgres Changes without refreshing the website. If Realtime is unavailable, the frontend falls back to a 5-second REST refresh.
- Added public.site_announcements with a single active row, RLS enabled, public read-only access, and no direct client writes. public.admin_set_site_announcement(text) is executable by authenticated users only and checks the designated admin UUID before changing or clearing the announcement.
- Added the table to supabase_realtime publication. Verified the table exists, is in the publication, anon/authenticated can SELECT, neither can directly INSERT/UPDATE, anon cannot execute the admin RPC, and authenticated can invoke the RPC (server-side admin check). A simulated non-admin call was rejected. No announcement was left active by the verification.
- Not yet browser-tested: actual WebSocket delivery to multiple open browsers, initial banner display, clear/replace, fallback polling, or mobile layout.


## Admin Panel reorganization and approved administrators — 2026-11-28

- Renamed the unlocked Game Access navigation entry to Admin Panel. Moved Manage Locks and Lock Admin controls into the Admin Panel. Added an Admin Panel sub-tab alongside Games and Announcements.
- The primary admin can add/remove existing players using their 15-digit Account ID. The server resolves public_id to the matching Auth UUID; IDs typed into the UI are not trusted as authorization by themselves.
- Added private.site_admins, private.is_site_admin(), and primary-admin-only RPCs to list/add/remove approved admins. Updated admin-only RPC checks and relevant RLS policies to use the shared server-side allowlist helper. The primary admin remains the only account allowed to manage the allowlist.
- Added per-browser Auto Panel Sign-In preference. When enabled, refresh checks the authenticated current identity against the server allowlist and unlocks the panel only when authorized. When disabled, an approved identity can manually unlock via the existing Admin Panel button.
- SQL checks confirmed the primary admin is seeded in the private allowlist, anon cannot read the allowlist or execute the access-check RPC, and authenticated users can call only the boolean access-check endpoint (which returns the server-side authorization result). Browser behavior and multi-account testing remain outstanding.
- Auto Panel Sign-In also stores the authorized Auth refresh session in browser storage only while the toggle is enabled, refreshes it on reload, and removes it when disabled. Player save identity remains separate from the admin session.


## Public Information page and administrator editor — 2026-11-28

- Added a public **Information** navigation tab and page. Its content is fetched from `public.site_information` and rendered as plain text with preserved line breaks; visitor-provided or admin-entered markup is never executed.
- Added Admin Panel → **Information** editor with a 20,000-character limit, character counter, Publish Information action, and Reload Saved Version. Published content persists across visitors and reloads; the public page refreshes from Supabase every 15 seconds.
- Added **Information Tab** to Manage Locks, including lock/unlock, timed lock, global disable, visitor overlay, and countdown. The new `information` lock row was seeded as unlocked; existing URL Runner and Games lock states were preserved.
- Applied Supabase migrations `add_site_information` and `harden_site_information_rpc`: `public.site_information` has RLS enabled, public SELECT only, direct client writes revoked, and `public.admin_set_site_information(text)` is a SECURITY INVOKER RPC executable by authenticated users only. It delegates to a non-exposed `private.admin_set_site_information(text)` SECURITY DEFINER helper that checks `auth.uid()` and `private.is_site_admin()` server-side; anon execution is denied.
- Verification: confirmed all three tab-lock rows exist; site information starts empty; anon/authenticated SELECT is granted while client INSERT/UPDATE is denied; anon cannot execute the admin RPC; authenticated can execute it. A non-admin simulated RPC call was rejected. A primary-admin write/read test succeeded inside a transaction and was rolled back, leaving content empty. Both inline JavaScript blocks passed V8 syntax compilation; no duplicate HTML IDs were found.
- Not yet browser-tested: visual layout, admin editing/publishing in a real session, cross-browser content refresh, Information lock/unlock and timer behavior, and mobile layout. The Information tab lock starts unlocked.
- Rollback anchor: the pre-feature `main` revision was `d9946bc080058fd62c40ce0b5e299422a6cbfe3e`. Reverting the feature would restore the prior `index.html` and remove the Information lock row and Information database objects; preserve any content entered by an admin before dropping the content table.



## 2026-11-28 — Reserved empty game slot

- Added one non-interactive **Empty Game Slot** card to the public Games grid. It appears after the published games and also appears when the library has no published games.
- The slot is presentation-only: it does not create a public.games row, affect the published-game badge, reserve a game ID, or change any existing game or player save.
- The card is intended as a visual placeholder for a future game.
- GitHub commit: 2a967d549d776d7cb2d4f00ef68c1289e4e3915f.
- Validation: exact source read-back and structural checks pending; no browser/mobile visual test performed.


## 2026-11-28 — Add Game action in Admin Panel

- Added an **Add Game** button to Admin Panel → Games, including when the published-games list is empty.
- The action asks for a title, creates a published starter game row using the existing games table and authenticated admin session, refreshes the library, and opens the admin source editor so the administrator can customize it.
- Added an Edit action to each managed game card so newly created and existing published games can be opened in the administrator source editor.
- No schema migration was needed. Existing game IDs, game saves, lock settings, and player data were not changed.
- Frontend commit: 21f703c8cce617a1f7280f232e7e2f93f9601df8.
- Validation: all 2 executable inline JavaScript blocks passed syntax parsing before commit. Database schema, RLS policy and table grants were inspected read-only; no game row was inserted during implementation. Browser interaction and live deployment rendering have not been tested.


## 2026-11-28 — Remove empty game placeholder and surface Add Game

- Removed the public Games page's decorative “Empty Game Slot / Reserved for your next game” card, including the no-games state.
- Moved **+ Add Game** from the dynamically rebuilt game-list content into the fixed Admin Panel header beside the Games tab. It is shown on the Games subtab and hidden on the other admin subtabs, so list refresh/rendering cannot erase it.
- The existing authenticated Add Game creation handler remains unchanged.
- Frontend commit: c6b3e60a1299efd20eee52a6e76f79fad7ff6eb1.
- Validation: all 2 executable inline JavaScript blocks passed syntax parsing; source read-back and structural checks pending. No database or player data changed. Browser/live deployment verification not performed.


## Game cover uploads and consistent Games cards — 2026-11-28

- Added an administrator-only **Game Cover Image** uploader inside Admin Panel → Games → Edit. It accepts JPG, PNG, or WebP files, converts them in the browser to optimized WebP (maximum 1600×900 and 2 MB), uploads to the existing public `game-thumbnails` Storage bucket, and updates that game's `image_url` field. Each game uses a stable object path so replacing a cover updates the existing file.
- Reused the existing `game-thumbnails` bucket (public delivery, 2 MB limit, WebP-only). Applied migration `allow_site_admins_to_manage_game_thumbnails`, replacing the root-admin-only insert policy with an authenticated `private.is_site_admin()` policy for Storage object management. Public visitors can view cover URLs; only server-verified site admins can manage objects.
- Normalized all public Games cards to the same 16:9 cover frame, including the no-image placeholder, with consistent card minimum height and object-fit behavior.
- Cleared Monster Tale's previously written GitHub Pages image URL because the static-file approach was not wanted; its image field is blank until an administrator uploads the cover through the editor. Removed the temporary static asset from the repository. No game source or player save data changed.
- Frontend commit: f6620e5a74eef10cefa3714ba304fca6679396e1. Temporary asset cleanup commit: 1f3cb63d9839c9c05d94681950c71d1b461dd43f. Storage policy migration commit: 6a806b60f23b49b3633c6d27cc3de279502379ef.
- Validation: both executable inline JavaScript blocks pass V8 syntax compilation; no duplicate HTML IDs; verified the Storage bucket settings and resulting admin-only policy; verified Monster Tale image_url is blank and the temporary asset reference is absent. Real browser upload and visual rendering have not yet been tested.

## Clicker cloud persistence — 2026-11-28
Contributor: Hayley (ChatGPT-assisted). Target: shared Supabase.

Updated published game `clicker_mx111eko` directly in Hunter's shared Supabase games table; no GitHub application code changes or Pages deployment. The existing game layout and financial mechanics are unchanged. Embedded game now loads before accepting progress, saves changed snapshots every 5 seconds through devhub:save with generation, supports toolbar Force Save, handles admin reset and stale generation, and checks generation periodically when idle. Snapshot includes cash, invested principal, profits, total earned, work count, unlocked/equipped careers, businesses and upgrades. Standalone local save and manual JSON export/import retained. Verified stored game contains load/save/force/reset handlers; zero Clicker save rows at verification. Browser tests pending (earn cash, force save, reopen same-origin tab, reset disposable player). Both main and development use the same live Supabase games table; this game update is immediately available when reopened. No other games modified.


## 2026-11-28 — Shared contributor tracking
Contributor: Hayley (ChatGPT-assisted). Target: documentation on main and development.

Record the directing contributor (Hayley, Hunter, both, or Unverified) on all future work, with target branch or shared Supabase, actual test results and next steps. Historical work is attributed only where confirmed; unlabeled older entries are unverified. Read the authoritative logs on main before resuming work on either branch. No application code or database changes in this documentation update.


## Clicker career balance update — 2026-11-28

- Contributor: Hunter (ChatGPT-assisted). Target: shared Supabase project `pqlywqqkdawrpxabnfmt`, game `clicker_mx111eko`.
- Reduced every career's job payout to 20% of its previous value (multiply by 0.20) and increased each non-starter career unlock price by 150% (multiply by 2.5). Starter Burger Flipper remains free.
- New payouts: Burger Flipper $288; Delivery Driver $1,520; Dog Walker $6,720; Lawn Care Owner $28,000; Real Estate Agent $136,000; Software Developer $768,000; Investment Banker $4,480,000; Tech Company CEO $25,600,000; Global Business Mogul $160,000,000.
- New unlock prices: Burger Flipper $0; Delivery Driver $450,000; Dog Walker $2,125,000; Lawn Care Owner $8,750,000; Real Estate Agent $37,500,000; Software Developer $200,000,000; Investment Banker $1,125,000,000; Tech Company CEO $6,250,000,000; Global Business Mogul $37,500,000,000.
- Updated only the Clicker game's `games.code` source. Investment returns, business income, game ID, cloud-save adapter and player progress were not changed. No save rows were modified or reset.
- Verification: read back the live source and confirmed all nine new career definitions; checked that representative old payout/cost pairs were absent; database returned the updated source timestamp and 23,350-character source. Browser gameplay and autosave regression were not run.
- Next: reload Clicker and verify the career cards, unlock requirements and job payouts in-browser; then test autosave without resetting any real player data.


## 2026-11-28 — Clicker Investments layout

- Contributor: Hunter (ChatGPT-assisted). Target: shared Supabase project, game `clicker_mx111eko`.
- Moved the **Invest Cash** card (amount field, Invest Money, Invest Maximum, Withdraw All, and no-offline-earnings note) above the investment summary cards for easier access on mobile.
- Kept the existing investment summary values, calculations, actions, game ID, and player progress format unchanged.
- Verification: live source read-back confirms the Invest Cash heading occurs before Invested Principal, Total Profit Earned, and Current Return Rate. Browser/mobile visual and cloud-save regression tests remain pending.
- No player save rows or database schema were changed. Next: reload Clicker on mobile and verify the new order and investment actions.


## 2026-11-28 — Clicker expanded upgrade catalog

- Contributor: Hunter (ChatGPT-assisted). Target: shared Supabase project `pqlywqqkdawrpxabnfmt`, game `clicker_mx111eko`.
- Expanded the Upgrades page to generate 300 distinct one-time purchases, with prices progressing from $15,000 through $1,000,000,000,000.
- Added five upgrade types, 60 each: career paycheck boosts (+2% each), business income boosts (+2% each), investment return boosts (+0.025 percentage points each per 30 seconds), global income boosts (+0.5% each), and business purchase discounts (-0.25% each, capped at 50% total discount).
- Preserved compatibility with the four previously existing upgrade flags so older player saves retain their existing effects. Existing career/business/investment progress and cloud-save format remain intact; new purchases use the existing upgrades object and save adapter.
- Verification: source read-back confirms generated 300-upgrade catalog and effect hooks; SQL independently calculated exactly 300 entries, minimum $15,000, maximum $1,000,000,000,000, and 60 in each category. Confirmed old upgrade save IDs are retained in cloud restore logic and old job payout logic is replaced.
- Browser testing, actual purchase testing, visual review, and cloud-save regression remain pending. No player save rows or schema were changed. Next: reload Clicker → Upgrades and test buying a low-cost upgrade, reload, and confirm it remains owned.


## 2026-11-28 — Clicker upgrade strength rebalance

- Contributor: Hunter (ChatGPT-assisted). Target: shared Supabase, game `clicker_mx111eko`.
- Increased the effect strength of the 300-upgrade catalog based on each upgrade's position on the $15,000–$1 trillion price curve. Power now scales as `1 + (index / 30)^2`, so upgrades in the $1M–$1T range become substantially stronger rather than remaining flat bonuses.
- Career and business upgrades now grant a scaled percentage bonus; investment upgrades add a scaled percentage-point return bonus per 30 seconds; global upgrades grant a scaled all-income bonus; business discounts scale upward with a 90% maximum discount.
- Upgrade cards now display the actual scaled effect. The existing four legacy upgrade effects and saved upgrade IDs remain compatible. No save schema, player save rows, or other game data changed.
- Verification: live source read-back confirms the scaled power formula, effect aggregation, visible amount formatting, 90% discount cap, and legacy save compatibility. Browser UI, purchase, balance, and cloud-save regression tests remain pending.
- Next: reload Clicker → Upgrades, inspect high-price effects, and test one purchase/save/reload without resetting player progress.


## 2026-11-28 — Clicker adds 300 careers

- Contributor: Hunter (ChatGPT-assisted). Target: shared Supabase project `pqlywqqkdawrpxabnfmt`, game `clicker_mx111eko`.
- Added 300 new careers to the existing nine, for 309 total. New unlock prices span $500,000 to $1,000,000,000,000,000 (one quadrillion) on a geometric progression.
- Generated 300 distinct career names across 30 industries and 10 roles. New career paychecks scale at 0.4% of unlock cost, from $2,000 at the entry end to $4,000,000,000,000 at the top end, before existing career/global upgrade multipliers.
- Preserved the original nine career definitions and their array indices, so existing owned/equipped career IDs remain valid. Existing unlock handler, career rendering, and cloud snapshot/restore use the expanded jobs array; no save schema or player save rows were changed.
- Verification: live source read-back confirms expanded array, price formula, career UI/unlock handler and restore validation hooks. Independent SQL calculation confirms 300 new entries, 300 unique names, $500,000 minimum, $1 quadrillion maximum, and paycheck range $2,000–$4 trillion. Source length 26,124 characters; source timestamp 2026-11-29 03:09:15 UTC.
- Browser testing of rendering, unlocks, equip/work payouts, mobile layout and cloud save/reload remains pending. No player save rows or schema changed.
- Next: reload Clicker → Careers and test a new career unlock and save/reload without resetting real player progress.


## 2026-11-28 — Clicker career ordering correction

- Contributor: Hunter (ChatGPT-assisted). Target: shared Supabase, game `clicker_mx111eko`.
- Corrected the Careers display to sort by ascending unlock cost, then ascending payout, while retaining each original jobs-array index in button handlers. This preserves existing owned/equipped career save indices.
- Unified all paid career payouts to 0.4% of unlock cost (rounded), while keeping the free starter career's $288 payout. This makes pay increase in step with career unlock price rather than the old nine starter payouts disrupting the expanded career progression.
- Verification: live source read-back confirms the payout normalization, sorted display, and existing unlock/equip handlers. SQL sample check confirms payout is non-decreasing as cost rises. Browser testing and real in-game save/equip regression remain pending. No player save rows or schema changed.
- Next: reload Clicker → Careers and confirm both cost and payout rise from top to bottom; test unlock/equip and save/reload.


## 2026-11-28 — Clicker per-career payout upgrades

- Contributor: Hunter (ChatGPT-assisted). Target: shared Supabase project `pqlywqqkdawrpxabnfmt`, game `clicker_mx111eko`.
- Added repeatable payout upgrades to every unlocked career. Each upgrade increases that career's base paycheck by 10% (additive per level); the equipped career's displayed and actual Work Job payout use the upgraded amount.
- First upgrade costs 25% of the career's original unlock price; each next level costs 18% more than the previous level (compounded). Because Burger Flipper is free, its first upgrade uses a $1,000 minimum price.
- Added per-career upgrade levels to the existing cloud snapshot/restore payload and default game state. Older saves without this field load with zero job upgrades; existing career indices and all player progress remain compatible.
- Verification: live source read-back confirms pricing, +10% payout, purchase UI, equipped display, actual paycheck calculation, and save/restore support. JavaScript syntax compilation passed. Example: a $1,000,000 career costs $250,000 for level 1 and $295,000 for level 2; level 3 produces +30% base pay. No player save rows or schema were changed.
- Browser purchase, UI, and cloud save/reload tests remain pending. Next: reload Clicker, upgrade an owned career, work it, then reload and confirm its upgrade level persists.


## 2026-11-28 — Clicker investment return rate

- Contributor: Hunter (ChatGPT-assisted). Target: shared Supabase game source, `clicker_mx111eko`.
- Increased the base investment return from 1% to 3% every 30 seconds. The existing Strategy legacy upgrade remains a 50% bonus over base, so it now gives 4.5%; purchased investment upgrades continue to add their existing percentage-point bonuses.
- Verified the live source contains the new rate formula and no longer contains the old 1% formula. No player save rows or schema were changed. Browser investment tick and cloud-save regression remain untested.
- Next: reload Clicker and verify the displayed rate and investment earnings.


### Investment payout timing clarification — 2026-11-28

- The 3% base investment return is accrued continuously in tiny increments on the game's approximately 1 ms game tick; it is not paid as one lump sum every 30 seconds. The 30-second period is the rate's reference period. The Strategy bonus remains 4.5% per 30 seconds, accrued continuously. Updated the dashboard wording to make this clear.
- Verification: live SQL read-back confirmed the 1 ms tick remains enabled and both initial and dynamic labels now say payouts are continuous. No player saves or schema changed. Browser timing/visual verification remains pending.


## 2026-11-28 — Clicker adds 2,000 businesses

- Contributor: Hunter (ChatGPT-assisted). Target: shared Supabase project `pqlywqqkdawrpxabnfmt`, game `clicker_mx111eko`.
- Added 2,000 generated business types across 50 industries and 40 business models, in addition to the original eight businesses (2,008 total).
- New business prices follow a geometric progression from $1 to $1 octillion (10^27, U.S. short scale). Each generated business earns passive income equal to 0.05% of its purchase price per second before existing business/global bonuses.
- Business cards display in ascending price order without changing the underlying business indices. Existing eight business definitions and save indices remain unchanged; old save arrays safely default new business counts to zero through the existing restore mapping.
- Updated the Businesses page description and show small passive-income amounts with precision. No new tables, schema changes, player save rows, or other games were modified.
- Verification: live source updated and returned the expected Clicker row with source length 29,174 characters. The catalog formula has 2,000 entries, 50 × 40 distinct industry/model combinations, and exact $1 / $1e27 endpoints by construction. Browser rendering, purchases, passive income, mobile layout, and cloud save/reload regression remain untested.
- Next: reload Clicker → Businesses and test the low-cost and high-tier cards, a purchase, passive income, and save/reload without resetting player progress.


## 2026-11-28 — Clicker business payout and price-scale adjustment

- Contributor: Hunter (ChatGPT-assisted). Target: shared Supabase project `pqlywqqkdawrpxabnfmt`, game `clicker_mx111eko`.
- Extended the 2,000 generated-business price progression from $1–$1 octillion (10^27) to $1–$1 decillion (10^33, U.S. short scale).
- Increased generated-business base passive income from 0.1% to 1% of purchase price per second, with a $1/second minimum. This makes the cheapest generated business pay $1/second; earnings scale with purchase price thereafter.
- Preserved the original eight businesses, business array indices, existing save format, and all player progress. No player save rows or schema changed.
- Verification: live SQL read-back confirms the decillion price formula and new payout formula are present, old formulas are absent, and the existing `devhub:load` / `devhub:save` hooks remain. Browser gameplay testing remains pending.
- Next: reload Clicker → Businesses and verify the first business shows at least $1/second, then test purchases, higher-tier payouts, and cloud save/reload.


## 2026-11-28 — Clicker business catalog reduced to 800 total

- Contributor: Hunter (ChatGPT-assisted). Target: shared Supabase project pqlywqqkdawrpxabnfmt, game clicker_mx111eko.
- Reduced generated businesses from 2,000 to 792, for exactly 800 total including the original eight businesses. Preserved the original eight definitions and indices; generated businesses retain their existing order and save-index mapping.
- Spread the same $1 to $1 decillion price range across 792 generated entries instead of 2,000, making the progression between businesses less crowded and harder to advance through. The generated-business payout remains 1% of purchase price per second, with a $1/second minimum.
- Updated the Businesses page description to say 792 additional business types and $1 to $1 Decillion. Existing business ownership counts, cloud snapshot/restore format, and load/save handlers are unchanged.
- Verification: SQL read-back confirmed 792 generated entries, 777 distinct rounded price points, exact $1 and $1e33 price endpoints, $1/second first payout, $1e31/second top payout, updated page text, and retained cloud load/save hooks. No player save rows, schema, or other games were changed.
- Browser purchase, progression, display, and cloud save/reload tests remain pending.
- Next: reload Clicker → Businesses and verify 800 total entries, the new price spacing, and purchases without resetting player progress.


## Latest Clicker business progression repair — 2026-11-28

- Contributor: Hunter (ChatGPT-assisted). Target: shared Supabase game clicker_mx111eko.
- Corrected a mismatch where generated business prices were based on one curve and payouts on another, so a very cheap business could pay far too much.
- The first ten generated payouts are $1, $10, $30, $60, $100, $150, $250, $400, $600, and $1,000 per second. Later payouts rise geometrically to $1e30/second.
- Generated purchase price is now payout × 1,000: $1,000 for the first $1/sec business through $1e33 ($1 decillion) for the top $1e30/sec business. Existing repeat-purchase multiplier, upgrade bonuses, original eight businesses, indices, save format, and player progress are preserved.
- SQL readback verified the formula, payout tier list, and page description. Browser UI/purchase and cloud save/reload testing remain pending. No player save rows or schema changed.
- Next: reload Clicker → Businesses and verify the displayed early-tier prices and payouts, then test one purchase without resetting player progress.


## 2026-11-28 — Clicker business pricing set to 25× income

- Contributor: Hunter (ChatGPT-assisted). Target: shared Supabase project `pqlywqqkdawrpxabnfmt`, game `clicker_mx111eko`.
- Linked every business's base purchase price to 25 times its base income per second, including the original eight and all 792 generated entries. Kept all business incomes and array indices unchanged.
- Preserved the existing 1.2× repeat-purchase multiplier: each additional copy of the same business costs 20% more than the previous one. Existing purchase discounts and business/global income upgrades remain active.
- Updated the Businesses page price-range description. Generated catalog now ranges from $25 for $1/sec to $25 nonillion for $1e30/sec.
- SQL verification: 792 generated entries and 792 distinct income tiers; first base price $25; top base price $2.5e31; first repeat prices $30 and $36; cloud load/save hooks preserved. No player save rows, schema, or other games changed.
- Browser display, purchase, and cloud save/reload tests remain pending.
- Next: reload Clicker → Businesses and test an early business purchase and its next-copy price without resetting player progress.


## 2026-11-28 — Clicker global marketplace and bulk trading

- Contributor: Hunter (ChatGPT-assisted). Target: live shared Supabase project `pqlywqqkdawrpxabnfmt`, game `clicker_mx111eko`.
- Added a dedicated Marketplace tab without replacing existing Clicker pages or changing game IDs.
- Added a deterministic 10,000-item catalog: 10 categories × 10 product families × 100 product variants. Includes groceries, electronics, phones/computing, furniture, vehicles, clothing, appliances, collectibles/art, tools, and sports/outdoors.
- Added Common, Uncommon, Rare, Epic, Legendary, and Mythic rarity labels; searchable/filterable catalog; sorting; paginated item cards; and a player inventory view.
- Added bulk buy/sell quantities of 1, 100, 1,000, 10,000, 100,000, and 1,000,000. Purchases are limited by available supply and current cash; sales are limited by owned inventory.
- Added estimated real-world reference prices and estimated worldwide quantities. Current reference examples include approximately 500 billion apples across variants, 7 million Tesla Model Y vehicles, and 2.3 billion iPhones; these are estimates, not a live global inventory feed.
- Each player's marketplace stock, demand, inventory, and transactions are stored inside the existing Clicker cloud snapshot. Prices respond to that player's purchases and sales; this is a per-player simulation, not a shared cross-player global exchange.
- Inventory value now contributes to net worth. Existing save version 1 remains compatible; older saves initialize empty marketplace fields. No new tables/schema, player save rows, or other games were changed.
- Verification: live SQL read-back confirmed source length 44,603 characters; JavaScript syntax passed; generator produced exactly 10,000 unique IDs across 10 categories; apple variants sum to the 500-billion estimate and Tesla Model Y variants sum to 7 million; bulk options and cloud snapshot/restore fields are present.
- Browser visual, transaction, performance, mobile, and cloud save/reload testing remain pending.
- Next: reload Clicker → Marketplace; test each bulk size, purchase/sale limits, rarity/category filters, and cloud save/reload without resetting player progress.


## 2026-11-28 — Clicker marketplace catalog redesign

- Contributor: Hunter (ChatGPT-assisted). Target: shared Supabase project `pqlywqqkdawrpxabnfmt`, game `clicker_mx111eko`.
- Replaced the visible repetitive 10-family × 100-variant marketplace with exactly 10,000 distinct listings: 2,500 cars, 2,500 food products, 2,500 furniture items, and 2,500 other goods.
- Car listings use 50 model families across model years 2017–2026 and five trim tiers. Food listings use 50 product types with package/treatment combinations. Furniture listings use 50 furniture types with material/size combinations. Other goods use 50 product families with brand/edition combinations.
- Updated the visible categories to Cars, Food & Groceries, Furniture, and Other Goods. Prices are approximate U.S. retail estimates, not individually verified live quotes. A single banana starts at $0.22 and a bunch of about six starts at $3.
- Preserved the original 10,000 marketplace entries at IDs 0–9,999 as legacy inventory references. The new 10,000 listings use IDs 10,000–19,999. Browse Market shows the new catalog; My Inventory can still display and sell old inventory. Existing save format, market state, six bulk-buy sizes, game ID, and cloud-save hooks remain unchanged.
- No schema or migration change. No player save rows were inserted, updated, or deleted. A read-only count found three existing Clicker save rows.
- Verification: source read back at 53,691 characters; one executable inline JavaScript block passed syntax compilation; generator test confirmed 10,000 new entries, 10,000 unique names, exactly 2,500 per category, preserved legacy IDs, and the $0.22 / $3 banana baselines. Required cloud load/save/force-save/reset hooks remain present.
- Not tested: interactive browser rendering, buy/sell actions, market price movement, mobile layout, or cloud save/reload in a browser.
- Next: reload Clicker and browser-test category counts, search/filter, all six bulk quantities, buy/sell caps, old inventory sale, and save/reload without resetting player data.


## 2026-11-28 — Clicker Marketplace removed; Mechanic special job added

- Contributor: Hunter (ChatGPT-assisted). Target: live shared Supabase project `pqlywqqkdawrpxabnfmt`, game `clicker_mx111eko`.
- Removed the Marketplace navigation item, full Marketplace page, generated catalog, buy/sell/search/filter/pagination logic, market inventory valuation, and marketplace fields from the Clicker save snapshot.
- Replaced it with a dedicated Mechanic Garage page, kept separate from the existing careers array so saved career indexes and unlocks do not shift.
- Added three selectable vehicle illustrations: 2025 Toyota Camry, 2025 Ford F-150, and 2025 Tesla Model 3. A repair order has four stages: engine inspection, oil/filter service, brake inspection, and final wheel/safety check. The player clicks to complete each stage.
- Completing the fourth stage awards 30% of the player's cash balance at that moment. The repair does not deduct money. The completed job increments the existing worked/earned stats and a new mechanicJobsCompleted counter.
- Active vehicle and repair stage, plus completed mechanic job count, are saved in the existing version-1 Clicker snapshot. Old version-1 saves without these fields remain compatible; old marketplace fields are ignored and omitted from subsequent snapshots. No database schema changes or player save row edits.
- Verification: updated live game source read back at 37,659 characters; one executable JavaScript block passed syntax compilation; no Marketplace UI, catalog, inventory, or trading code references remain; all four cloud message hooks remain. A logic simulation with $1,000 cash verified a final-stage payout of $300, cash becomes $1,300, worked/completed counters increment, and the repair order clears. Cloud snapshot includes mechanic progress/count and excludes marketplace state.
- Not tested: interactive browser rendering, car selection, all four button clicks in a real iframe, visual appearance on mobile, or live cloud save/reload/force-save/reset. No player save rows or schema were changed; only the Clicker game's source row was updated.
- Next: reload Clicker → Mechanic; test each car, four repair stages, 30% payout at different balances, reload during an active repair, and cloud save/reload. Do not reset player progress.


## 2026-11-28 — Clicker top balance display repair

- Contributor: Hunter (ChatGPT-assisted). Target: shared Supabase game `clicker_mx111eko`.
- Fixed the Cash Balance, Net Worth, and Passive Income summary cards: values stay on one line, use tabular numerals, and no longer split digits vertically. On narrow/mobile screens the three summary cards stack full-width with the label and complete value on one row.
- Preserved the existing cash, passive-income, and net-worth calculations and all game/save logic. No player save rows, schema, or other games were changed.
- Verification: live source read back; the executable inline JavaScript block parsed successfully; read-back checks confirmed all three original value renderers remain and the responsive no-wrap layout is present.
- Not tested: actual browser rendering on iPhone/desktop. Reload Clicker and confirm the three summary values display correctly at mobile width.
- Next: browser-check the balance cards on mobile and desktop; adjust only if a real device still clips the values.


## 2026-11-28 — Correct mobile balance bar layout

- Contributor: Hunter (ChatGPT-assisted). Target: shared Supabase Clicker game `clicker_mx111eko`.
- Correction to the earlier balance display adjustment: restored the three summary cards (Cash Balance, Net Worth, Passive Income) to one horizontal row on mobile instead of stacking them vertically. Reduced mobile card padding and value font size so complete values have more room while staying on one line.
- The earlier vertical-stack adjustment was not the intended UI; this change restores the top-row arrangement. Money calculations, formatters, save logic, and player data were not changed.
- Verification: live source read back; mobile three-column CSS and all three existing balance renderers confirmed; executable JavaScript block parsed successfully.
- Not tested: actual iPhone/browser visual rendering. Reload the Clicker page to verify the top-row balance bar on the device.
- Next: only make further sizing adjustments if the actual phone display still clips a specific value.


## 2026-11-28 — Clicker balance values fit their cards

- Contributor: Hunter (ChatGPT-assisted). Target: shared Supabase game `clicker_mx111eko`.
- Corrected the three top summary values (Cash Balance, Net Worth, Passive Income) to use compact currency notation for large amounts, including K/M/B/T and higher suffixes through Vg. This prevents extremely long balances from extending outside the cards.
- Replaced the prior mobile overflow-visible rule with constrained text sizing and hidden overflow; kept all three cards in one horizontal row.
- Preserved underlying money calculations, game progress, and cloud-save format. No player save rows, schema, or other games were changed.
- Verification: live database read-back confirmed all three summary renderers use compact formatting, the high-number suffix scaling is present, overflow-visible is absent, and the three-column top row remains. Standalone formatter tests passed for values from zero through 1e60 and negative balances.
- Not tested: actual iPhone/browser rendering. Reload Clicker and check the three cards at the same screen width where the digits previously overflowed.


## 2026-11-28 — Clicker mobile balance-card layout correction
- Contributor: Hunter (ChatGPT-assisted).
- Target: shared Supabase live Clicker source (`public.games.id = clicker_mx111eko`).
- Screenshot diagnosis: the game was still using its desktop two-column layout at the iPhone's embedded viewport width because the responsive breakpoint was only 650px; this left the balance cards squeezed into a narrow right-hand column. The card labels were forced onto one line and clipped.
- Change: raised the responsive breakpoint to 900px so the sidebar becomes a horizontal navigation row on this viewport; balance labels and values can wrap instead of being cut off. Existing compact balance formatting and game/save logic were preserved.
- Testing: SQL read-back confirmed the 900px breakpoint, wrapping styles, all three balance elements, and compact cash rendering. No player save rows or schema were changed. Actual iPhone/browser visual retest remains pending until the page is reloaded by the user.
- Blocker: no interactive browser/device session available to verify the rendered result directly.
- Next step: reload the Clicker game and confirm the three cards fit; if needed, use a fresh screenshot for a final viewport-specific adjustment.


## 2026-11-28 — Correct the remaining mobile balance overflow

- Contributor: Hunter (ChatGPT-assisted). Target: shared Supabase live Clicker source (`public.games.id = clicker_mx111eko`).
- The previous mobile CSS still contained `overflow:visible` on balance values, so long amounts could extend outside their cards despite the earlier compact formatter. Replaced that rule with a single-line, width-constrained value style and ellipsis; reduced label sizing and constrained labels as well. Kept the three balance cards in one horizontal row at the top.
- Preserved money calculations, compact formatter, autosave/cloud persistence, and all player data. No save rows or schema changed.
- Verification: live SQL read-back confirms the mobile `overflow:visible` rule is gone, both labels and values are constrained, and the three-column top row remains. Actual iPhone/browser visual test is still pending.
- Blocker: no live browser session to inspect the rendered page.
- Next: reload the game and visually check the top row; if any specific card still looks wrong, use a screenshot to make a viewport-specific adjustment.


## 2026-11-28 — Fix Clicker embedded mobile viewport layout

- Contributor: Hunter (ChatGPT-assisted). Target: live Supabase Clicker game `clicker_mx111eko`.
- User screenshot showed the game still rendering the desktop two-column sidebar/main layout inside the DevHub player, leaving the dashboard compressed to the right and all three balance cards too narrow. The previous 900px media breakpoint was not activating in the embedded iPhone view.
- Raised the responsive breakpoint to 1200px so the game switches to its single-column page layout and horizontal navigation in the embedded viewport. Preserved the three balance cards in a single horizontal row at the top, with constrained card text.
- Preserved game logic, balance values, and cloud autosave. No player save rows, schema, or other games changed.
- Verification: live SQL read-back confirms the 1200px breakpoint exists, the old 900px breakpoint is absent, and the responsive single-column layout is present. Actual iPhone visual retest remains unverified.
- Next: reload the Clicker page on the iPhone and confirm the sidebar is horizontal and the dashboard uses the full available width.


## 2026-11-29 — Repair malformed Clicker mobile stylesheet

- Contributor: Hunter (ChatGPT-assisted). Target: shared Supabase live Clicker source (`public.games.id = clicker_mx111eko`).
- Investigation of the user's iPhone screenshot showed the desktop sidebar was still active. The actual cause was literal backslash-n escape text inside the embedded `<style>` block around the media-query rules, making the responsive CSS malformed; changing the breakpoint alone could not fix it.
- Normalized the literal escaped newline sequences to real line breaks within the Clicker stylesheet only. This preserves the existing 1200px mobile breakpoint, single-column layout, horizontal navigation, and three-card balance row. No game logic, balance calculations, cloud saving, player save rows, schema, or other games were changed.
- Verification: live SQL read-back confirms there are no remaining literal backslash-n sequences in the Clicker style block and confirms the 1200px media rule plus horizontal sidebar/single-column declarations are present. No interactive iPhone browser test is available, so visual success is not yet confirmed.
- Blocker: must be visually checked in the embedded iPhone player after reloading the game.
- Next step: reload Clicker and verify the sidebar becomes horizontal and the dashboard uses the full width.


## 2026-11-29 — Replace the Careers list with dashboard career progression

- Contributor: Hunter (ChatGPT-assisted). Target: shared Supabase live Clicker source (`public.games.id = clicker_mx111eko`).
- Removed the Careers navigation tab, the separate Careers page/list of 309 jobs, and the Browse Careers shortcut. Added a Career Progression card directly beside the Work Job card on the dashboard.
- Progression now offers up to 10 upgrades for the currently equipped job. Each upgrade raises that job's paycheck by 10%; the existing upgrade price formula is preserved: 25% of the job's base unlock price (minimum $1,000), increasing by 18% per upgrade. After level 10, the panel offers the next unowned career at its existing configured unlock price; buying it equips that career. Career unlocks are sequential after the currently equipped career. Existing job ownership and upgrade records are preserved.
- Added a 10-step progress display and a hard cap preventing an 11th upgrade. Existing work payouts, investments, businesses, autosave, and cloud save format are unchanged. No player save rows or schema changed.
- Verification: live SQL read-back confirms the Careers nav/list and Browse Careers button are absent; dashboard progression panel, render refresh, next-career gating, 10-upgrade limit, +10% payout formula, and existing 1.18x upgrade price progression are present. No browser interaction test was available.
- Blocker: actual visual layout and click-through progression still need in-game testing.
- Next: open Clicker, test 10 upgrades, then purchase the next career and confirm progress autosaves.


## 2026-11-29 — Repair Clicker career panel JavaScript parse error and restore cloud loading

- Contributor: Hunter (ChatGPT-assisted). Target: live Supabase Clicker source `public.games.id = clicker_mx111eko`.
- User reported the progression upgrade button was missing and the displayed cash remained at the default $5,000; working did not increase cash.
- Root cause: the inserted `renderJobs()` template literal contained literal backslash-escaped quote characters inside JavaScript template expressions, producing invalid JavaScript. This prevented the game script from executing, so cloud loading did not run, the default $5,000 markup remained visible, and `workJob()` returned because `cloudReady` was never set.
- Corrected only the inserted progression-function region by converting those escaped quote sequences to normal JavaScript quotes. Verified the region contains no remaining escaped quote sequences, `render()` calls `renderJobs()`, the dashboard progression panel exists, and the Careers tab remains removed.
- Checked `player_game_data` read-only: three Clicker save rows remain present; latest saved cash across the rows was $657,035.4483916756. No player save row was changed, deleted, or reset. The live source still gates work on cloud readiness, so once the script parses, normal cloud restore should supply each player their own saved balance.
- Existing +10% payout and 1.18x upgrade price progression are unchanged; 10-upgrade cap remains.
- Verification: SQL read-back confirms the corrected JavaScript quote sequences, render hook, panel markup, and preserved save rows. No actual browser runtime test available; user must reload to verify cloud restore and work button.
- Next: fully close/reopen Clicker; confirm the previous saved balance loads and Work Job increases it, then confirm the progression card shows the upgrade button.


## 2026-11-29 — Full Clicker startup and career progression audit

- Contributor: Hunter (ChatGPT-assisted). Target: shared Supabase live Clicker source `public.games.id = clicker_mx111eko`.
- Audited the complete 39 KB game source, including markup, all script code, render functions, job handlers, cloud save/load bridge, and boot sequence. The progression renderer had a nested template-literal expression that failed JavaScript parsing (`Missing } in template expression`). Since the browser parses the whole script before executing it, none of the startup code ran: the progression card stayed blank, cloud loading never started, and Work Job returned because `cloudReady` stayed false.
- Rewrote only `renderJobs()` using straightforward string concatenation (no nested template literals). Kept the progression panel next to Work Job, 10 upgrades, +10% paycheck per level, existing upgrade cost formula (25% of base career price, minimum $1,000, compounded by 1.18x), and sequential next-career unlock after level 10.
- Verification: fetched the entire updated source and compiled the full script with V8 (`new Function`) successfully. Executed the startup sequence in a mocked iframe/browser environment: it issued `devhub:load`, rendered the upgrade button at level 0, restored a sample cloud snapshot, and a Work Job test raised cash by $288 and incremented worked/earned. Progression simulation completed all 10 upgrades (payout $288 -> $576), then successfully unlocked the next career. This is a code/runtime simulation, not a real iPhone browser test.
- Read-only save inspection found three existing `player_game_data` rows for this game; none were changed. Their saved balances included $657,035.4483916756, $20,840, and $19,400. The correct account-specific record is selected by the DevHub load bridge; do not manually copy another player's balance.
- No player save rows, schema, game calculations outside career progression, business/investment systems, or autosave bridge were modified.
- Blocker: no connected live browser session to confirm the iPhone page and actual account's cloud response.
- Next: user should fully reload Clicker; verify that their own saved balance is restored, the Upgrade Job button appears, and Work Job increases cash. If cloud loading still fails, inspect the parent DevHub message bridge and request/response logs next.


## 2026-11-29 — Sequential 15-purchase progression for all 800 businesses

- Contributor: Hunter (ChatGPT-assisted). Target: approved live Supabase Clicker source `public.games.id = clicker_mx111eko`.
- Replaced the Businesses tab's 800-card list with a single active business card. The businesses follow their existing configured array order, beginning with Lemonade Stand. The player can purchase the current business until its owned count reaches 15; then it disappears from the purchase list and the next business becomes available. The purchase handler rejects attempts to buy a non-current business or exceed 15 for the current business.
- Shows current business position out of 800, owned count out of 15, completed-business count, 15-step progress indicator, current per-unit passive income, and next purchase price. After all 800 businesses reach 15, the tab shows a completion message.
- Preserved existing configured business names, base costs, income, escalating 1.2x purchase cost formula, business multipliers, passive income calculation, net worth calculation, and existing `businessCounts` save array. Existing counts were not reset or rewritten; businesses with 15 or more existing purchases are treated as completed and retain their passive income.
- Updated Businesses tab description to explain the 15-purchase unlock rule. No player save rows, schema, career logic, investment logic, or cloud save/load code modified.
- Verification: fetched live source after update; full JavaScript syntax check passed. Extracted business definitions and confirmed exactly 800 businesses. Simulated all 12,000 purchases in sequence: each business became current only after the prior one reached 15, and the progression completed all 800. Renderer simulation confirmed exactly one business card is shown initially (Lemonade Stand, 0/15) and purchase button disables when cash is insufficient. No actual iPhone browser interaction test available.
- Next: reload the live Clicker game and open Businesses to confirm the first unfinished business and existing owned counts display correctly.


## 2026-11-29 — Fix career paycheck reset at career 10

- Contributor: Hunter (ChatGPT-assisted). Target: live Supabase Clicker source, `public.games.id = clicker_mx111eko`.
- Fixed the sharp paycheck drop when progressing from the ninth starter career to the first generated career. The first generated job previously had a $500,000 unlock price and a $2,000 base paycheck, despite the last starter job paying $160,000,000.
- Adjusted the generated-career unlock-price curve to begin at $45,000,000,000 and retain the $500,000,000,000,000,000,000 final endpoint. Since generated career pay is 0.4% of unlock price, the first generated career now pays $180,000,000, a 12.5% increase over the preceding starter career. Subsequent generated career payouts rise smoothly instead of resetting to a tiny amount.
- Preserved all 309 career slots (9 starter + 300 generated), career names/industry-role sequence, existing saved ownership and upgrade indices, 10 upgrades per career, business and investment logic, and cloud save/load. No player save rows or balances were changed.
- Verification: compiled the complete live game script successfully; confirmed 309 total jobs, 300 generated jobs, first generated base pay $180,000,000, and final generated base pay $2,000,000,000,000,000,000. Live SQL update returned the Clicker game row and updated source length 40,524 characters.
- The optional suggestion to reduce the total career count by 25% was not applied; doing so would change the agreed 309-career progression and could affect saved progress. Awaiting clarification before changing the count.
- Next: reload Clicker and confirm the paycheck after career 10 no longer drops. No real browser session was available for an interactive test.


## 2026-11-29 — Reduce active Clicker careers to 250

- Contributor: Hunter (ChatGPT-assisted). Target: approved shared Supabase live Clicker source `public.games.id = clicker_mx111eko`.
- Reduced the active career progression from 309 to 250 total careers (9 starter + 241 generated). Rebalanced the 241 active generated career unlock prices so they rise smoothly from $45,000,000,000 to the existing $500,000,000,000,000,000,000 endpoint. Active career prices were verified to be strictly increasing.
- Kept all 309 underlying career definitions and their original array indices so existing cloud-save ownership, equipped-career IDs, and upgrade indices remain compatible. The 59 careers beyond the active 250 are retained as legacy definitions for old saves but cannot be newly unlocked. Existing paycheck calculations and 10-upgrade progression remain intact.
- Updated career progress/stat counting to the active 250. Mechanic Garage is now locked until all 250 active careers are unlocked, matching the earlier requested unlock condition; both starting and completing a repair job enforce the gate.
- No player save rows or balances were edited. Read-only verification found the same three existing save rows. Full live script syntax compilation passed; extracted career data confirmed 250 active careers, 241 generated active careers, increasing prices, preserved 59 legacy slots, and the mechanic gate. No live browser/iPhone test was available.
- Next: reload Clicker and confirm the career progression ends at career 250 and the Mechanic Garage displays its 250-career unlock requirement.


## 2026-11-29 — Fix Clicker business price reset after starter businesses

- Contributor: Hunter (ChatGPT-assisted). Updated live Clicker source `public.games.id = clicker_mx111eko`.
- Root cause: generated businesses used a small hard-coded `incomeSteps` array beginning at $1, then fell back to a separately scaled formula. This caused generated business prices to drop sharply below the final starter business.
- Replaced the generated business income/price progression with one smooth exponential curve across all 792 generated businesses. The first generated business now costs $5.6 billion (12% above the final starter business at $5 billion); generated business prices increase strictly through the final business. The final generated income endpoint remains $1e30, with purchase price calculated consistently as 25x income.
- Preserved all 800 business names/order, the existing 15-purchases-per-business progression and 1.2x repeat-purchase scaling, and all player save data. No player save rows or balances were modified.
- Verification: complete live script syntax passed; extracted all 800 business definitions and confirmed strictly increasing base prices from the final starter through the final generated business. No live browser test was available.
- Next: reload Clicker and confirm the business purchase price no longer resets after the starter businesses.


## 2026-11-29 — Clicker upgrade menu and market simulation

- Contributor: Hunter (ChatGPT-assisted). Updated the live Clicker source in `public.games` (`id = clicker_mx111eko`). No GitHub Pages deployment or branch merge was performed.
- Upgrade menu: purchased permanent upgrade cards now disappear immediately; remaining cards move up. Existing upgrade prices, powers, and purchase rules are unchanged.
- Added separate Stocks, Real Estate, and Cryptocurrency pages while leaving the original Investments deposit/return calculations intact.
- Stocks: 200 distinct listed-company tickers with static 2024 historical reference closes where available and rounded reference estimates for the remaining entries. Prices move locally in a simulated market every 10 seconds; there are no API keys, live quotes, or real-money trades. Public historical-price archive used for covered symbols: https://github.com/securities-js/market-data.
- Cryptocurrency: 25 named assets, including Bitcoin, Ethereum, XRP, Solana, Dogecoin, and others. Starting prices are approximate 2024 reference values; local simulated movement is used instead of live market feeds. Purchases use game cash only.
- Real estate: 300 generated homes across 20 city markets, with prices from approximately $53,000 to $61.38 million and annual rental yields from 3.5% to 5.9%. Rent is paid on an accelerated game clock (one game second represents one rental day). Each home supports 10 upgrades, each adding 5% to its rent yield; upgrade costs increase by 1.2x per level.
- Added holdings, property ownership/upgrades, and market prices to the existing cloud snapshot/restore data. Existing version-1 saves remain compatible; no database schema change was needed. Rental income is included in passive income, and stock/crypto/property values are included in net worth. No player save rows or balances were directly edited.
- Verification: live source read back after update; embedded JavaScript syntax passed; mocked runtime verified 200 unique stocks, 25 unique crypto assets, and 300 unique properties; stock/crypto buy and sell paths passed; property purchase, upgrade, and rent-credit tick passed; cloud snapshot/restore preserved new holdings; old version-1 saves restored with defaults; purchased upgrade disappeared from the menu.
- Limitation: no real browser/iPhone session was available, so final visual layout and live host autosave behavior still need a player-side check. Next: reload the live Clicker, open each new page, and verify that purchases persist after reload.


## 2026-11-29 — Add quantity and price confirmation before market purchases

- Contributor: Hunter (ChatGPT-assisted). Updated live Clicker source `public.games.id = clicker_mx111eko`.
- Stock purchases now ask for the share quantity, calculate the current share price and total, and require explicit confirmation before cash or holdings change. Fractional shares are supported to six decimal places.
- Cryptocurrency purchases now ask for coin quantity, display current per-coin price and total, and require confirmation. Fractional coin quantities are supported.
- Real-estate purchases ask how many homes to buy. The home on the selected card is included first; any additional homes are selected from the least expensive remaining unowned listings. The confirmation lists the first eight properties and the full total before purchase.
- All purchase flows validate positive quantities, available cash, and quantity limits. Cancelling the prompt or confirmation does not purchase anything. Existing selling, holdings, market prices, and cloud save fields are unchanged.
- Verification: live source read back; embedded JavaScript syntax passed; mocked runtime test confirmed buying 2 AAPL shares for $500.84, 0.5 BTC for $46,714.50, and 2 homes for $123,000 after showing each quote and confirmation. Holdings and cash changed only after confirmations. No live browser/iPhone test was available.


## Live Clicker update — 2026-11-29

- Removed the Stocks and Cryptocurrency tabs, pages, catalogs, buy/sell handlers, simulated price updates, and portfolio valuation from the live Clicker game (`public.games.id = clicker_mx111eko`).
- Kept the original Investments system and Real Estate (300 homes, rental income, and property upgrades) intact.
- Existing saved stock and crypto holdings are converted once into cash at their last saved simulated prices when an older save is loaded. Existing cash, investments, businesses, careers, property ownership/upgrades, and mechanic progress are preserved. New cloud snapshots no longer contain stock/crypto data.
- Embedded JavaScript syntax check passed; static checks confirmed removed market features have no remaining references and the retained features/cloud-save bridge remain present. No real player save rows were edited. No interactive browser test was available.


## URL Runner YouTube status — 2026-11-29
- Development branch `index.html` now converts YouTube watch, youtu.be, Shorts, live, embed, and playlist URLs into official privacy-enhanced embeds. Other URLs remain unchanged.
- Code-level URL conversion and JavaScript syntax checks passed. Real browser playback and restricted-video fallback still need testing.
- This is development-only. Main application code and deployment were not changed.


## 2026-11-29 — Restore game descriptions in both editors

- Contributor: Hunter (ChatGPT-assisted). Target: main website frontend and shared Supabase database.
- Restored the Game Description field in the shared editor used by both Admin Edit and the per-game Edit Code button. Existing descriptions load into the field; descriptions are limited to 2,000 characters and update the Games Library card after the server confirms the save.
- Added `database/restore_game_description_editors.sql` with separate admin and per-game-code RPC paths. Admin changes are checked with `private.is_site_admin()`; per-game changes require a signed-in player and a valid game-specific editing code. Public wrappers are SECURITY INVOKER, private helpers are permission-limited, and no description data or player save rows were reset.
- GitHub main frontend commit: `32f94975932ab62a3f6db2f917be5d58b8e5aabf`. SQL migration applied to Supabase project `pqlywqqkdawrpxabnfmt` and consolidated migration file committed as `9bcba57eec094d6f3e0bd1028b162ed249f5ae54`.
- Verification: read back the main `index.html`; both executable inline JavaScript blocks compiled successfully; no duplicate HTML IDs; confirmed description field and both RPC paths. Database read-back confirmed both public RPCs are SECURITY INVOKER and executable by authenticated only, with the private helper grants restricted to authenticated. Security advisor no longer flags the new description RPCs; pre-existing unrelated advisor findings remain.
- Browser test of both editor modes and live GitHub Pages cache/deployment completion remain unverified in this session. No player data was modified.
- Next: reload the live site, test Admin Edit and Edit Code separately, save a description, and verify the Games Library card shows it after reload.


## 2026-11-29 — Visitor game problem reports (development only)

- Contributor: Hunter (ChatGPT-assisted). Target: `development` branch; shared Supabase migration prepared but not applied.
- Added a public **Report Problem** button on the Games tab. Visitors can select an available game and submit a plain-text description limited to 300 characters; the game ID/title are stored with the report.
- Added **Admin Panel → Problem Reports**, which loads the 100 most recent reports for authorized administrators. Report content is rendered as text, not HTML.
- Added `database/game_problem_reports.sql` with RLS enabled, authenticated visitor INSERT access (the site creates anonymous Auth sessions), and SELECT access restricted by `private.is_site_admin()`. No public report-reading, update, or delete permission is granted. Reports are not tied by foreign key to games, so deleting a game will not erase its reports.
- Verification: development `index.html` read back from GitHub; both executable inline JavaScript blocks passed V8 syntax compilation; no duplicate HTML IDs; static checks confirmed the public entry point, 300-character validation, submit endpoint, and admin-only loading guard. Live database table/policies were not changed or applied. Browser submission/admin viewing not tested.
- Blocker: the shared Supabase schema is production data infrastructure. The SQL migration is prepared but requires explicit approval before application. The frontend is on `development` only; main/live deployment has not been changed.
- Next: obtain approval to apply the migration to shared Supabase, test visitor submission and admin-only viewing, then request separate approval before merging/deploying.


## 2026-11-29 — Visitor game problem reports (main)

- Contributor: Hunter (ChatGPT-assisted). Target: main website frontend and shared Supabase project `pqlywqqkdawrpxabnfmt`.
- Added a public **Report Problem** button to the Games tab. Visitors choose a game and submit a plain-text report limited to 300 characters; the game ID, title, message, and timestamp are stored.
- Added **Admin Panel → Problem Reports**, showing the 100 newest reports with the game name, message, and submission time. Only authorized site administrators can read reports. Visitors can submit but cannot read, edit, or delete reports. Report content is inserted/rendered as text, not HTML.
- Added `database/game_problem_reports.sql` and applied Supabase migration `add_game_problem_reports`. The table has RLS enabled, authenticated visitor INSERT policy, admin-only SELECT policy, and no foreign key to games so historical reports are retained if a game is removed. No existing player/game data was changed.
- Frontend commit: `e12e53b66e749d3823b34da8d8c5e4a2cc3d9427`; SQL file commit: `4f863c3cab5cd98143fa8a48351daade4ef8bae6`.
- Verification: main `index.html` static JavaScript syntax check and duplicate-ID check passed; database table/policy/grant read-back and actual browser submission/admin display remain to be checked. No sample report was inserted.
- Next: test the live website as a visitor and an authorized admin, including the 300-character limit and admin-only report visibility.


## 2026-11-29 — Problem report author ID and shared-password visibility

- Contributor: Hunter (ChatGPT-assisted). Target: main website frontend and shared Supabase project `pqlywqqkdawrpxabnfmt`.
- Problem Reports now display the submitting player's 15-digit public Account ID. A database trigger derives that ID from `auth.uid()` and `player_profiles`; the browser cannot choose or spoof the stored reporter ID. Reports submitted before this update show an unavailable/older-report label.
- Settings → Profile now has a Show/Hide control for the shared-account password while it is being entered to create, update, or join an account. The entered value remains visible in the open profile window after success so it can be copied/recorded, and is cleared when the profile window closes. Existing stored passwords cannot be retrieved because only bcrypt hashes are stored; no plaintext password is saved or exposed to reports/admins.
- Applied Supabase migration `add_problem_reporter_account_id`; no existing reports or player data were changed. Updated `database/game_problem_reports.sql` to include the idempotent column and trigger definition.
- Frontend commits: `9b481e22fb36b63d0116912f3565e00de75570c6` and `410bd0f97f09190074f54cd66f93687c8f24b0e4`. SQL source commit: `2adc2174d1b514d7698c9f8183726aa228624576`.
- Testing: database migration applied successfully. Browser interactions and live Pages deployment still need verification; no test report was submitted.
- Blockers: the pre-existing bcrypt hash cannot be reversed to show an old password.
- Next step: verify report submission displays the correct Account ID in Admin Panel and verify Show/Hide in Settings on the live site.


## Player ID sign-in and cross-device saves (2026-11-29)
- Settings → Profile now displays the automatically generated 15-digit Account ID and supports setting a 5–15 digit password, signing in with an Account ID/password, and signing out.
- Added the `player-id-account` Supabase Edge Function. Passwords are handled by Supabase Auth; the website stores only an ID-to-auth-user mapping, never a plaintext password. First-time setup transfers the existing player profile, `player_game_data`, and `game_save_codes` rows from the anonymous user to the password-backed account, preserving saves.
- Game launch now requires a password-backed signed-in account and directs guests to Settings → Profile. Game saves remain keyed to the authenticated `user_id`.
- Admin → Other Profiles now has a confirmed Delete ID + Saves action. It deletes that profile's game saves and auth account; it does not run automatically.
- Shared Supabase migrations: `add_player_id_password_signin` (private mapping table created but not used by the client) and `publish_player_login_mapping_service_only` (service-role-only public mapping table). Source SQL: `database/player_id_accounts.sql`.
- Edge Function deployed: `player-id-account`, version 4, JWT verification enabled.
- Contributor: Hunter (ChatGPT-assisted). Target: main + shared Supabase. Testing: migrations applied and Edge Function v4 deployed; static source review only. Account transfer and deletion also include the separate game-save-code table. Browser sign-up/sign-in, cross-device save restoration, and deletion flow still need live browser verification. Existing player saves were not reset or deleted during this implementation.
- Next: verify account creation/login on two devices, game save restoration, and admin deletion on the live site; then check the GitHub Pages deployment.


## 2026-11-29 — Profile sign-in persistence and unified save controls

- Reworked Settings → Profile to show one **Save Everything** action for the Account ID password, shared-account password/create-or-join flow, and nickname; legacy action handlers remain hidden behind that single button.
- Replaced separate Sign In and Sign Out controls with one button that changes label/action according to the current session.
- Password entry fields are visible while the page is open and are not cleared when the Profile modal closes. Stored credentials remain securely hashed; the site cannot retrieve or display a password after it has been saved, so users must keep their own private copy.
- Fixed session recovery so an expired/invalid signed-in refresh token is not silently replaced by a new guest identity. The existing Account ID remains available for a fresh sign-in; the login endpoint can obtain a temporary guest caller session if the prior browser session cannot refresh.
- No database schema changes, player-save resets, or player-data deletions were made for this fix. The existing player-id-account Edge Function was not changed.
- Contributor: Hunter (ChatGPT-assisted). Target: main. Verification: both inline JavaScript blocks compile, no duplicate HTML IDs, one visible Save Everything button, one visible Sign In/Log Out button, and all three password inputs are visible. Real browser reload/sign-in and cloud-save restoration testing remains outstanding; GitHub Pages deployment was not verified.
- Relevant frontend commits: 85f56cf1f98a6581eac1d303a85258d4ce4909b4, c633f10ae4fa58581ca5422d8c69a9c7aaa530ac, 3a9d393638108c8b15c6af7c224d81c5b15f323c, 23409311c38f2afc6a339a3b91fbec2027cbd5cb, 16de75fd9b40c70dda3e078721c98b500695538a.

- Final validation follow-up commit: c61de1e6e53d909a7233a5e99d36a5c561a484d6 (nickname baseline and cooldown handling for the unified Save Everything action).


## 2026-11-29 — Separate Settings account controls and shared connections

- Rebuilt Settings → Profile account area into separate Create Account, Sign In, and Sign Out controls. Create Account protects the automatically generated Account ID; Sign In accepts an existing 15-digit ID and password; Sign Out is a separate action and is disabled while signed out.
- Added account overview statuses for whether the Account ID password and shared-account password are set, plus the shared-account name, number of other linked player profiles, and number active within the last 90 seconds. Counts exclude the current player.
- Added a refresh control for connection counts and refreshes after joining/leaving a shared account.
- Passwords remain securely hashed on the server. The UI reports whether a password is set and provides visible fields to create/change it; it does not reveal previously saved plaintext passwords because those are not stored.
- Kept Save Everything for the profile nickname/shared-account save flow; Account ID creation is a distinct action as requested.
- Supabase migration applied: private.get_shared_player_account_state now returns connections and online_connections. SQL is tracked in database/shared_account_connection_counts.sql.
- No player saves were reset or deleted. No Edge Function changes were made.
- Contributor: Hunter (ChatGPT-assisted). Target: main. Static validation: inline JavaScript compile check passed, no duplicate HTML IDs, and the separate buttons/connection fields are present. Browser sign-in/reload and live GitHub Pages deployment still need end-to-end verification.
- Frontend commits: 78a176dcfcc5120e5b07caa7e9a73223eb0dfceb, d7b43adc346751db90d33d0dd52ffbd6d53aaf40, 65abd94cae8c2244e25db261287dc1377608d4ce.


## 2026-11-29 — Account and profile flow repair follow-up

- Investigated recent production Supabase logs: the Account ID setup Edge Function was returning HTTP 400 on setup attempts, while the profile and shared-account details RPCs were returning HTTP 200. This isolated the account-creation failure to the Auth setup path rather than the profile read/RPC path.
- Reworked the player-id-account Edge Function (version 5): it now derives an Auth-compatible internal credential from the user's numeric Account ID password, uses a clean Auth client for sign-in instead of reusing the caller-JWT client, and uses a valid reserved example.com synthetic email address. User-facing passwords remain 5–15 digits. Existing mapped accounts retain a legacy password scheme and are upgraded after a successful login.
- Added public.player_login_accounts.password_scheme (default legacy; allowed values legacy/derived_v1). Applied to Supabase and tracked in database/player_login_password_scheme.sql.
- Repaired Settings → Profile: shared-account username now has its own field instead of reusing the nickname field; nickname changes no longer rename/leave shared accounts; profile/account operations explicitly use the visitor/player session even while Admin Panel access is active; account creation/sign-in success is not rolled back in the UI merely because the optional connection-count refresh fails.
- Shared connection-count SQL was tested by simulating both the owner and a member against the existing shared account. Both views correctly reported two other connected profiles and one online connection. RPC execute privileges were checked: authenticated can execute the account/profile RPCs; anon cannot.
- Verified Edge Function is ACTIVE at version 5 with JWT verification enabled; static checks on the updated frontend are still required. No player saves were reset or deleted. No production test account was created.
- Contributor: Hunter (ChatGPT-assisted). Target: main.


## 2026-11-29 — Verification results for account/profile repair

- Ran 10 isolated handler tests against the current frontend function bodies with mocked Supabase responses: Sign In/Sign Out button states; profile load and separate nickname/shared username; Create Account handler; Sign In handler; shared-account create; shared-account join fallback; nickname save independent of shared account; Sign Out cleanup/logout/reload; Save Everything success path; and derived Auth credential character-policy check. All 10 passed.
- Re-ran frontend static validation on main: both inline scripts compile, there are no duplicate HTML IDs, and the Create Account, Sign In, Sign Out, shared username/password, Save Everything, and connection-count controls are present.
- Supabase checks: Edge Function player-id-account is ACTIVE at version 5 with JWT verification enabled; password_scheme column is present; authenticated role can execute account/profile RPCs and anon cannot. Shared-connection function test passed for both an owner and a member, each receiving two other profiles and one online connection for the current test account.
- Production logs showed the previous version-4 Account ID setup requests returning HTTP 400. Version 5 is deployed with a derived internal Auth credential and clean Auth client; no version-5 end-to-end request has yet appeared in logs.
- Limitation: a live browser session against GitHub Pages could not be run from this test environment, so this is handler/database verification, not a full browser-to-Auth end-to-end sign-in test. GitHub Pages publish status remains unconfirmed.
- No production test accounts were created; no player saves were reset or deleted.

- Additional backend unit tests executed against the deployed version-5 Edge Function source with mocked Supabase clients: Account ID setup (including a 5-digit numeric password), derived-scheme login, and legacy-scheme login/upgrade. All 3 passed; the setup test verified synthetic email creation, mixed-character internal Auth credential, mapping scheme, and profile transfer.


## 2026-11-29 — Restore nickname-only profile and guest game access

- Contributor: Hunter (ChatGPT-assisted). Target: main website frontend.
- Removed the recently added Account ID create/sign-in/sign-out panels and shared-account username/password/connection controls from Settings → Profile. The existing nickname editor and 24-hour nickname cooldown remain.
- Changed the profile save action to save the nickname only. Removed the profile UI handlers for Account ID and shared-account actions; the separate admin-side player-account deletion call remains intact.
- Removed the game-launch block that rejected anonymous players. Games now open using the existing automatic anonymous visitor session; no interactive player sign-in is required to launch.
- Preserved game source retrieval, tab locks, admin controls, nickname/profile data, existing save rows, and all database records. No Supabase schema, Edge Function, account mappings, or player saves were deleted or reset.
- Verification: both executable inline scripts compile; no duplicate HTML IDs; account/shared-account profile controls are absent; nickname editor remains; guest launch passed a mocked anonymous-session handler test.
- Live browser test and Pages publish confirmation remain pending.
- Frontend commit: 5e69a972ce7ca80a4cc57bfef76f13f5ba48c206.


## 2026-11-29 — Player registration and Account ID repair

- Contributor: Hunter (ChatGPT-assisted). Target: main and shared Supabase project `pqlywqqkdawrpxabnfmt`.
- Root cause: the Auth signup trigger inserted `player_profiles.user_id` but the required `public_id` column had no default or profile trigger to generate it. New anonymous signups therefore failed when creating the player profile, which blocked profile-dependent actions and game launch.
- Added a private sequence and SECURITY DEFINER BEFORE INSERT trigger to assign each new profile a unique 15-digit public Account ID. The ID is generated server-side and cannot be selected by the browser.
- Applied migration `restore_15_digit_player_account_ids`; SQL is tracked in `database/restore_15_digit_player_account_ids.sql`.
- Verification: transaction-scoped synthetic Auth signup created a profile with Account ID `100000000000000`, passed the 15-digit range check, and was rolled back. The main inline app script compiles; all 77 inline onclick handlers reference functions present in the application script; no duplicate HTML IDs.
- Limitation: no real browser session or GitHub Pages deployment test was available. Existing Admin Panel authorization was intentionally deleted at the user's request and has not been recreated; admin-only buttons remain unavailable until an administrator is deliberately re-established.
- Next: verify fresh anonymous signup, Account ID display/copy, nickname save, game launch, and cloud save in a real browser; separately ask before restoring any admin access.
- Migration commit: `a2afe30b1f282b3dd9064d30ec1c148ff4041f8c`.


## 2026-11-29 — Latest game-launch repair

- Updated `acquireVisitor()` to validate cached access tokens against Supabase Auth before reusing them, preventing deleted/stale Auth user IDs from being inserted into `player_profiles`.
- Invalid anonymous sessions follow the existing refresh/re-registration path; non-anonymous sessions are not silently replaced.
- No database or player data changes. Main commit: `e61efb4c53a02073e425013af14717f7e470a4d4`.
- Browser verification is still required after the site refreshes.


## Latest game-launch recovery update — 2026-11-29

- Production logs showed that Supabase Auth can accept a JWT after its Auth user has been deleted; validating the token through `/auth/v1/user` alone therefore did not prevent stale IDs from reaching `player_profiles`.
- `index.html` now captures PostgREST error codes and, if anonymous-player registration fails specifically with the Auth-user foreign-key error, clears that browser's stale anonymous session, creates a new anonymous session, and retries registration. Non-anonymous sessions are not automatically replaced.
- Main commit: `0c73af75d9c867e5329f754cf42f55cfeae8f027`. No database or player data changes.
- Remaining verification: confirm the Pages publish and test Play Now in a real browser; this environment cannot interact with the user's browser UI.


## Player session recovery
If a device retains an Auth session for a user removed during the authorized account reset, `ensureVisitor()` must recover from the `player_profiles_user_id_fkey` error by clearing only `devhub_player_session_v1`, acquiring a fresh anonymous visitor session, and registering it. Do not clear unrelated local storage or local game restore data. Admin session handling must remain separate.


## 2026-12-03 — Admin Panel code required on every entry

- Contributor: Hunter (ChatGPT-assisted). Target: main.
- Changes: removed the Admin Panel email/password form and replaced it with the access code `01000010`. Every Admin Panel entry now requires this code, including the primary administrator. Opening the sign-in dialog first clears any current admin unlock; automatic identity-based unlock and saved admin-session restoration are removed. After the code is entered, the current authenticated player identity must still pass the server-side `check_site_admin_access` allowlist check.
- Shared Supabase: no database, permission, or player-data changes.
- Testing: both executable inline JavaScript blocks passed syntax compilation; static checks confirmed the code prompt is present, email field and auto-unlock paths are absent, and the server allowlist check remains required.
- Blockers: interactive browser testing has not been performed.
- Next step: browser-test incorrect/correct code, allowlisted/non-allowlisted accounts, and repeated Admin Panel entry.
