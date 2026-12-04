# Development log

## 2026-11-27 — Phase 0 audit continuation
- Branch: `gameplay-persistence-standard`, inspected head `cadba4df48afcc7a40c1ca7bf1bdec640d28e20b`.
- Re-read `PROJECT_CONTEXT.md`, `AGENTS.md`, `ROADMAP.md`, and `DEVELOPMENT_LOG.md` on main before continuing.
- Reviewed branch host bridge, iframe sandbox, and reusable autosave template. No application files changed.
- Supabase: confirmed project healthy and existing public application tables/RLS; no new table required. Read-only audit confirmed save/reset RPCs are SECURITY INVOKER, authenticated-only, and use transaction-scoped advisory locks.
- Blocker: authenticated clients retain direct INSERT/UPDATE privileges and own-row RLS permission on `player_game_data`, bypassing `expected_generation` and the advisory-lock save path. No live permission or schema change was made; this requires explicit approval and a safe RPC/privilege redesign.
- Tests: database/catalog inspection only. No save/reset test writes and no player data modified. Browser/local-preview matrix not run because GitHub network access and an interactive browser were unavailable in this environment.
- Next: obtain approval for the live Supabase security fix, then complete Phase 0 local browser tests using disposable identities. No merge or deployment.


## 2026-11-27 — Gameplay persistence and roadmap handoff
- Contributor: Hayley (ChatGPT-assisted).
- Main: Force Save toolbar committed at aa5b3b39411e7120b7dde895d9c5fac069b17dbf; GTA adapter updated in Supabase. Four successful save requests and one persisted progress row observed at 8:07 PM EST. This verifies database saving, not every browser flow.
- Development branch: gameplay-persistence-standard. Generation-aware host enforcement and reset polling commit cfd7a67721ce1660299e4fe314189d35cebb29eb; AGENTS.md and templates/game-with-autosave.html added. No deployment initiated.
- Main PROJECT_CONTEXT.md documentation refreshed at bc258de199e6ab6aa124fc737b75c4ca39bb4e87.
- Roadmap organized into 12 phases (0–11) covering all eleven feature requests. Future features are planned, not implemented.
- Remaining: Phase 0 local browser tests for two-user isolation, cross-tab restore, autosave, draft persistence, force save and open-session reset. Review generation enforcement and direct write grants. Use disposable test data only.
- Next step: read all handoff files and test Phase 0 on gameplay-persistence-standard. Do not merge/deploy without permission.

## Entry template
Date / phase / branch / commit:
Changes:
Database migrations and permissions:
Tests performed and actual results:
Known issues / unverified:
Next task:
Approval / release status:

## Documentation consolidated on main
Roadmap, rules, log and standalone template copied to main for easier discovery. Untested host changes remain on gameplay-persistence-standard. No application merge or deployment requested.


## 2026-11-27 — Approved Phase 0 Supabase security fix

- User approved the narrowly scoped live Supabase security change.
- Applied migration `route_player_game_saves_through_generation_guard` to project `pqlywqqkdawrpxabnfmt`.
- Revoked authenticated INSERT and UPDATE on `public.player_game_data`; retained SELECT and the public save RPC.
- Added non-exposed `private.save_player_game_data_generation_guard(text,jsonb,bigint)` as a SECURITY DEFINER helper with an empty search_path and fully qualified references. It enforces authenticated identity, JSON-object input, expected-generation validation, and the existing advisory-lock protocol before writing.
- Kept `public.save_player_game_data(text,jsonb,bigint)` SECURITY INVOKER and preserved its signature by delegating to the private helper. The private schema is not usable by anon; helper EXECUTE is granted only to authenticated.
- Verification: catalog checks confirmed authenticated direct INSERT/UPDATE are false, SELECT is true, authenticated can execute the public RPC, and anon cannot use private schema or execute the helper. Security advisors did not flag the new helper. Existing unrelated advisor warnings remain.
- Integration test limitation: a transaction-scoped synthetic UUID could not be used because it did not exist in `auth.users`; no synthetic auth user was created. The configured admin UUID had no player profile. Successful save-path verification after this change is therefore pending. No player progress data was changed.
- Browser tests were not run. No app code was changed, no branch was merged, and no website was deployed.
- Follow-up: add matching migration SQL to `gameplay-persistence-standard`, test save/stale/reset with disposable authenticated test identities, then complete the Phase 0 browser matrix. Keep Phase 0 open.


## 2026-11-27 — Phase 0 migration file synchronized

- Branch: `gameplay-persistence-standard`.
- Added `supabase/migrations/20261128013628_route_player_game_saves_through_generation_guard.sql`, matching the narrowly scoped migration previously applied to Supabase with user approval.
- Commit: `fb563dbd5d2accac248cfe65d796ff67c310c127`. Read the new file back from GitHub and confirmed the committed SQL content.
- No application code or live database objects were changed in this session. No player data was written, reset or deleted. No browser or integration tests were run.
- Remaining: safe post-migration integration tests require a disposable authenticated identity; browser matrix still requires an interactive preview. No merge/deployment permission was requested or used. Phase 0 remains open.

## Thumbnail upload — 2026-11-27
Implemented on `thumbnail-upload` branch (index.html commit 02089c73348eb3cde2ab2930f3b0c6f5be0cc26f). Admin game editor supports JPG/PNG/WebP selection, local preview, resize and upload on game save; URL input remains. Storage setup and tests are in THUMBNAIL_UPLOAD_SETUP.md on that branch. Public artwork only, including draft thumbnails. No live bucket or policy created, browser tests pending; do not merge or deploy until approved. Integrate with other approved branch changes without overwriting them.

## Thumbnail upload follow-up
Thumbnail editor changes copied to main (bf6e4cf1a5cddd82ee0eaffa611da8ae9d8f719c). Supabase game-thumbnails bucket created: public artwork, WebP only, 2 MB limit, designated admin-only INSERT policy. Browser upload still requires verification. Existing thumbnail URL option retained. User prefers main rather than new branches; no unrelated gameplay changes merged. GitHub Pages may automatically publish main; actual deployment status not verified.


## 2026-11-27 — 15-digit public account IDs

- Branch: `main`; live website deployment may be triggered automatically by the repository's deployment configuration. User explicitly approved committing the requested feature to main.
- Database: applied migration `20261128024629_add_unique_15_digit_player_ids` to Supabase project `pqlywqqkdawrpxabnfmt`. Added `player_profiles.public_id` as a generated 15-digit identity with unique and range constraints. Added a private Auth signup trigger to ensure future Auth users receive a profile; its function is not executable by anon or authenticated clients.
- Existing profile backfill verification: 4 profiles, 4 distinct IDs, all exactly 15 digits. Existing Supabase UUIDs remain unchanged and continue to back all authentication, ownership and save relationships.
- Frontend: Games header displays the 15-digit public ID with Copy ID action. Admin player list displays public IDs and selected-user reset resolves the public ID to the internal UUID before calling the existing reset RPC.
- Repository migration SQL added at `supabase/migrations/20261128024629_add_unique_15_digit_player_ids.sql`.
- Validation: application inline JavaScript parsed successfully with a JavaScript syntax check. Read-back verification confirmed the ID display, copy handler, admin lookup and reset conversion.
- Not tested: real signup trigger execution, browser UI, clipboard permissions, mobile layout and admin reset from a browser. No test Auth users were created; no player data, games, Auth UUIDs or save generations were changed.
- Important limitation: existing player identity is Supabase anonymous sign-in stored in browser storage. This gives a stable account within that browser profile but is not yet a recoverable email/password account or cross-device login.
- Remaining: Phase 0 browser release-gate tests; Phase 1 Settings tab and browser verification; browser verification for Creator, moderation and passcode UI. Creator publishing and access-code backend/frontend are now implemented; see the 2026-11-27 update below.


## 2026-11-27 — Creator publishing moderation and game access codes

- User asked to move faster and authorized the feature work and live Supabase migrations.
- Live migrations applied and matching SQL committed on `main`:
  - `20261128025336_add_creator_game_publishing_review`: creator submissions are immutable snapshots of a saved draft revision; one pending submission per draft; creators can cancel pending requests; admin-only SECURITY DEFINER moderation RPC approves/publishes or rejects with a required note.
  - `20261128025551_add_secure_game_passcodes`: per-game access settings with bcrypt hashes; private settings and failed-attempt tables; admin-only set/replace/disable RPC; verification RPC with five failed attempts per 15-minute window; server-side publisher/admin exemption.
- Frontend: Creator submission button, status/review note, cancel pending; Admin Creator Requests panel with creator 15-digit ID, title/version/date, sandboxed preview, Accept & Publish and Decline with reason; Code button beside every game; Access Code controls for each published game in Admin Game Manager.
- The published version changes only on admin approval of the exact submitted snapshot. Later draft edits do not alter a pending or already approved snapshot. The publisher exemption is checked server-side against `games.creator_id`.
- Test: rolled-back SQL transaction using existing Auth identities verified creator submit, draft edit after submit, admin queue visibility, approval status, denial of another player's submission read, wrong passcode rejection, correct passcode acceptance, publisher bypass and disabled-code access. No test records persisted.
- A first passcode test found a PL/pgSQL variable-name collision (`current_user`); function was corrected to `v_user_id`, migration file synchronized, and the full SQL test then passed.
- JavaScript syntax passed for all executable inline scripts (JSON data script excluded). Browser/mobile UI and actual Data API round-trips remain unverified.
- Limitation: code requests/approval distribution is not a workflow in the app; users need to receive the passcode from the game owner/admin outside the app. HTML/CSS/JS in a single HTML document is supported; additional languages need a separate runtime.
- Live Supabase schema changes and `main` commits were authorized by the user. GitHub Pages deployment may trigger automatically; deployment status has not been checked.


## 2026-11-27 — Secure game-source access follow-up

- Live migrations `20261128025612_secure_game_access_codes_and_sources` and `20261128025940_remove_legacy_public_game_access` applied and committed at matching migration paths.
- Public game metadata remains readable, but anon/authenticated have no SELECT grant on `public.games.code`. Game source is fetched only through `get_game_source`, which checks published status, owner/admin exemption and the private hashed access code before returning source.
- Passcode settings and attempt counters are stored in the non-exposed `private` schema with RLS and no client table grants. `get_game_access_state`, `set_game_access_code` and `get_game_source` are the supported RPCs. Old public access-code functions/tables were removed after verifying both legacy tables were empty.
- Frontend reads metadata without source, uses the gated source RPC to play, edit or unpublish games, and uses the new access-state/set-code RPC signatures. Creator is exempt server-side; public clients cannot retrieve protected source from the REST games table.
- Test: rolled-back transaction approved a creator submission, set a code, verified another user was told a code was required, missing/wrong code did not return source, correct code returned source, and publisher loaded source without a code. Confirmed no SELECT privilege on the `games.code` column for anon or authenticated.
- Remaining: browser/mobile UI and full autosave regression tests. No live game rows or player progress changed.


## 2026-11-27 — Move privileged game workflows into private schema

- Applied migration `20261128030004_move_privileged_game_workflows_to_private` and committed the matching SQL file. Sensitive SECURITY DEFINER implementations for game source, access-state, passcode management and moderation now live in the non-exposed `private` schema. Authenticated clients use narrow SECURITY INVOKER public RPC wrappers.
- Re-tested after the migration: rolled-back SQL transaction successfully submitted and approved a creator draft, enabled access code, confirmed code-required state, confirmed correct code returns source, confirmed publisher bypass, and confirmed non-admin cannot change access settings.
- No persistent test rows, game rows or player save data were created or modified.


## 2026-11-27 — Final creator/publishing/access validation

- Applied and committed `20261128030158_index_creator_and_game_access_foreign_keys`. Consolidated creator draft SELECT RLS and added supporting indexes for new foreign keys.
- Performance advisor no longer flags unindexed foreign keys for the new creator, submission, game-owner or private access tables. Remaining performance warnings relate to pre-existing tables/policies; unused-index INFO findings are expected while new tables are empty.
- Verified final counts: no creator drafts/submissions/passcode settings/access-attempt rows were left by tests; original game count (1) and player save count (1) remained unchanged.
- Confirmed game source column is not selectable by anon/authenticated; metadata remains selectable and authenticated source access is gated through public SECURITY INVOKER RPC wrappers backed by private SECURITY DEFINER functions.
- Browser/mobile and live Data API round-trip tests remain pending. No test accounts or persistent test records were created.

## 2026-11-27 — Final Creator/Publishing/Passcode verification

- Re-audited the current main-branch frontend and live schema/migrations.
- Fixed a source-integrity flaw in the player launch path: cached local game content can no longer override the source returned by the gated get_game_source RPC. Commit: a0ef7bac9bab578a5dbb44b0d67ccc0a725aa021.
- Validation: all executable inline JavaScript blocks parsed; embedded JSON blocks parsed; required Creator/review/player/account UI IDs were present.
- Rollback-only SQL integration test passed: creator draft submit, edit after submission, cancellation, resubmission, admin queue visibility and approval, missing/wrong/correct passcode, publisher bypass and disabled-code access. The transaction rolled back.
- Live audit: 4 profiles with 4 distinct 15-digit IDs; anon/authenticated cannot select game source; anon cannot execute the gated source RPC. Existing data counts remained 1 game and 1 player save; no creator submissions or passcode attempt/settings rows were left behind.
- Browser/mobile UI and actual browser Data API round-trips remain unverified because no interactive browser was available. No test accounts were created, and no player data was changed.
- Next: browser/mobile regression pass when an interactive browser is available; keep Phase 0 cloud-save release-gate checks open.
- Approval: user authorized main-branch commits and the live database migrations for this feature. Deployment completion was not independently confirmed.

## 2026-11-27 — Separate Game Testing area

- User reported that creator testing should not interfere with the existing Games page. Added a distinct Game Testing tab and page, moved the sandbox preview there, and left the public Games Library renderer sourced only from the shared games collection.
- Saved drafts now appear in a private testing list with Test buttons; unsaved code can be previewed in the testing area without saving or publishing it.
- Commit: 142ce4cfd8983290d24f65d3df146555557d74a0.
- Validation: all executable inline JavaScript and embedded JSON blocks parse; required testing and existing game page IDs are unique. The only duplicate ID detected ("c") predates this change and was left untouched.
- Browser/mobile visual regression testing remains outstanding.


## 2026-11-27 — Creator code copy for save review

- Added **Copy Code for Save Review** beside Preview Game in Creator. The handler copies the full current source, checks the existing 200 KB limit, uses Clipboard API where available, and falls back to a temporary selected textarea; failure is surfaced in Creator status.
- Existing publishing behavior is unchanged: saved draft source remains part of the immutable submission snapshot and is available in Admin Creator Requests. No checkbox, save flag or database migration was introduced.
- Read-back verification: button and handler present; publish submission and code snapshot references remain present. Browser clipboard behavior and actual game save compatibility are not yet tested.
- Next: paste the copied source into ChatGPT for review against the required DevHub autosave template; complete browser clipboard and Phase 0 cloud-save round-trip tests when browser access is available.


## 2026-11-27 — Remove Game Creator and Game Testing

- At the user's request, removed the Game Creator and Game Testing tabs/pages, admin Creator Requests panel, and Creator draft/submission client-side workflows from `index.html`.
- Kept the existing Games Library and admin Game Manager, including published game management, access-code controls, player identity and cloud-save host bridge. The legacy admin Import Saved Drafts path for pre-existing locally stored games was left intact; it is separate from the removed Creator workflow.
- No Supabase migrations were applied and no database rows or player data were deleted. Creator draft/submission tables and policies remain in the database but are no longer used by this frontend.
- Commit: 206f2b9e2753da846287295b83c0ae5678636762.
- Validation: all remaining executable inline JavaScript and embedded JSON blocks parse; Game Creator, Game Testing, Creator Requests and creator draft/submission client identifiers are absent from the frontend. Browser/mobile visual regression and deployment status are unverified.


## 2026-11-27 — Shared Owner Code editing

- Fixed the Games Library Code button: it now opens a dedicated **Edit Code** editor instead of calling `playGame(gameId, true)`, which previously launched unprotected games.
- Added **Change Owner Code** in the admin Game Access panel. The administrator can set or rotate the global code; no default secret is seeded. Anyone with the code can edit the source of any published game.
- Added a responsive source-editor modal with password entry, gated source loading, 200 KB limit, and save action. Saving updates only `public.games.code` for the existing game ID, leaving publication metadata and player cloud saves intact. Existing per-game Access Code and player Game Save Code behavior remain separate.
- Applied live migration `20261128035813_add_global_game_owner_code` and added matching SQL at `supabase/migrations/20261128035813_add_global_game_owner_code.sql`. The shared code is bcrypt-hashed in private storage; client table access is revoked. Authenticated RPC calls are gated by the code, and failed attempts are rate-limited to five per 15 minutes per user with a 15-minute block.
- SQL verification ran inside a transaction and rolled back: admin set a temporary code; wrong code was rejected; correct code loaded the existing game source; the update RPC accepted the unchanged source. Privilege checks confirmed anon cannot execute the new RPCs and clients cannot read the hash table.
- Frontend verification: all three executable inline scripts compile. No real game source, game metadata, or player save rows were changed during testing. Browser/mobile UI, actual signed-in player round-trips, and deployment are not yet verified.


## Per-game game-editing codes — 2026-11-27

- Replaced the global Owner Code with a unique editing code for each published game. In Game Access, the administrator can set, replace, or disable the code beside each game. The backend rejects a code value already assigned to a different game.
- The Games Library **Edit Code** prompt now asks for that game's code. Correct codes load and update only the matching game's HTML source. Source updates preserve the game's ID, metadata, publication state, and player save rows. Player Access Codes and Game Save Codes remain independent.
- Added migrations `20261128040502_add_per_game_owner_edit_codes` and `20261128040605_remove_shared_global_owner_code`. The private schema stores bcrypt hashes only, with per-user/per-game attempt tracking and a five-failures/15-minute lockout. The old global code functions and hash tables were removed.
- Rollback-only SQL verification used three temporary game rows: two distinct codes were accepted; a duplicate code assignment was rejected; code A retrieved only game A; code A was rejected for game B; code B retrieved game B; code B could not update game A; code A could update game A. The transaction was rolled back. No real game rows or player saves were changed.
- Commits: application UI `53a6a5c15f185313adb16178c6a88e931ebadcb8`; migration files `258ef45243b5c13a796913d9aef8acc0f055bf6b` and `9f1b30d86a38a7482f2c5a8d51c153a3ef0a5193`.
- Pending: run full inline JavaScript syntax checks and browser/mobile interaction tests, verify admin setup and player edit/save through the UI, and confirm production deployment behavior. No deployment was independently verified.


## Game Save menu restore-cache fix — 2026-11-27

- Fixed the reported “couldn't find local restore variable” failure. The frontend referenced `localRestores` in several handlers without declaring it; added a page-lifetime `Map` beside `activeGame` so the Game Save Code restore and close/reopen flows can access the cache.
- No Supabase schema, live game source, game metadata, cloud save rows, or player data were changed.
- Validation: fetched the committed `index.html`; both executable inline scripts compile successfully; confirmed one declaration and six references to `localRestores`.
- Commit: `ee6d5cfee35c2bb901c35a874dce82180df41145`.
- Pending: real browser/mobile interaction test of opening and closing the Game Save Code menu, restoring a 25-digit code, and reopening the game. Deployment status is not independently verified.


## 2026-11-27 — Follow-up: local restore cache scope

- User supplied a screenshot showing `Can't find variable: localRestores` when saving from the per-game Edit Code screen. The earlier lexical declaration did not resolve the served-page error.
- Refactored the cache to the explicit page-level `window.localRestores` property and updated all references, including editor save, restore, and game-open flows. This avoids relying on a lexical binding being visible to every invoked handler.
- Commit: `9c7169fc4324a9caec51ae3cb684f3ce187243c9`.
- Verification: fetched the committed file back from `main`; confirmed one initializer and seven references; all three inline JavaScript blocks passed syntax compilation. No Supabase schema or data, game source, game metadata, or player saves were modified.
- Browser/mobile reproduction test and deployed revision check remain pending.


## 2026-11-27 — Game last-updated display

- Added `source_updated_at` to `public.games`, with a private trigger that updates it using `clock_timestamp()` only when `code` changes. Applied migrations `20261128041456_add_game_source_last_updated_timestamp` and `20261128041533_use_wall_clock_for_game_source_updates` to project `pqlywqqkdawrpxabnfmt` and committed matching migration files on `main`.
- Updated the Games Library fetch/model and rendered `Last updated: <localized date/time>` directly above each game's Play Now button.
- Verification: synthetic test game inserted, source updated, timestamp advancement asserted, and synthetic row deleted; frontend read-back confirmed timestamp mapping and both REST select paths; all three inline JavaScript blocks compiled successfully. No actual game rows or player save records were modified.
- Existing games' first timestamp is the tracking-start baseline because no historical source-edit timestamp existed. New edits are accurately timestamped.
- Browser/mobile UI verification and deployment status remain unverified.


## 2026-11-27 — Shared game library connection fix

- Diagnosed the stuck Games Library loading state: `public.games` had an RLS SELECT policy for published rows but no SQL SELECT privilege for `anon` or `authenticated`. The client request could therefore fail; the catch handler logged the error but left the UI saying it was connecting.
- Applied `GRANT SELECT ON public.games TO anon, authenticated` via migration `20261128041830_grant_public_read_access_to_games`; committed migration SQL as `269d85d7d6513791a9fa09d05bb8400bf7f9cfb5`. Existing RLS remains the row-level restriction for public published-game reads.
- Added a visible load-error state and Try Again button; admin manager now displays its load error too. Frontend commit `f0e0ccd5c8344ee559b5066b2803d27f132013f1`.
- Verification: both `has_table_privilege` checks returned true; migration history lists the grant migration; all three inline JavaScript blocks passed syntax compilation. Actual mobile/browser fetch and visual verification remain pending.


## 2026-11-27 — Per-game announcements

- Added optional `games.game_announcement` text (maximum 500 characters, empty by default). Edit Code screen loads and saves the announcement with the game's source using `update_game_content_with_owner_code`; same per-game editing-code verification is applied. Both values update atomically, without changing game ID, publication metadata, or player saves.
- Games Library shows the announcement above its game's thumbnail and hides the box when empty. Current page rerenders immediately after save; other open pages receive it on the existing 15-second shared-library refresh.
- Applied Supabase migration `20261128042234_add_per_game_announcements`; committed migration SQL in `supabase/migrations/20261128042234_add_per_game_announcements.sql` (commit `18da4bc53c674cadfa2cc6fed88d300db8521471`). Frontend commit `8151bc4fc76c8a772c31f7945023f824fa8ecc12`.
- Tests: transaction-scoped synthetic announcement write/read succeeded and rolled back; authenticated/anon RPC privileges verified (auth allowed, anon denied); all three inline JS blocks compile. No real game or player save records changed.
- Browser/mobile visual testing remains pending.


## 2026-11-28 — Settings menu and unique player nicknames

- Added a Settings menu on the left side of the top navigation. Profile opens a nickname editor; Other Profiles appears only while the admin panel is unlocked.
- Added nickname and nickname-change timestamp fields to `player_profiles`. Nicknames are trimmed, 2–20 characters, limited to letters/numbers/spaces/underscore/hyphen, and globally unique case-insensitively. Players can change their own nickname once every 24 hours. The admin can search profiles and edit other players' nicknames from Settings → Other Profiles.
- Added secured RPCs: `set_player_nickname` validates caller ownership or the designated admin UID and enforces the 24-hour self-change cooldown; `get_player_nicknames` returns only public IDs and nicknames via an invoker wrapper and private helper. Direct nickname table writes were not granted.
- Applied migration `20261128130238_add_unique_player_nicknames`; migration SQL committed at `supabase/migrations/20261128130238_add_unique_player_nicknames.sql`. Migration file commit `61ea3f2d7e423ed18c1b29f03a524edc80963314`; provisional file removed in `15ef7e0f3653be8b20244313ee58c2c12cf46ba4`. Frontend commits `72fd1bcbce0584fe6a6cb61b8c98cc9ade1ed308` and `1caaffc55408f4ac640a04dc14c7d8bf7b606e3b`.
- Tests: all inline scripts compiled; function privilege checks passed (authenticated only); rollback-only admin call showed first update succeeds and immediate second update is denied by cooldown; transaction rolled back; case-insensitive duplicate was rejected by a temporary unique-index probe. Verified admin profile remained unchanged and no profiles currently have nicknames. No player save records were touched.
- Security advisor no longer reports the public nickname listing as an exposed SECURITY DEFINER function. Existing unrelated advisor findings remain unchanged.
- Browser/mobile visual testing is still pending.


## 2026-11-28 — Gunfire Slayers game added

- Added `games/gunfire-slayers.html` to `main`; source commit `c88590d46be1cc12d917b40267cd9118d085f1e6`, gameplay/stat fixes `deefd6942289ef8d7b16d884d0b117e1eb3c80c7` and `191d6ce9f31306e603f2b2f2d5ef8911087e034f`.
- Inserted published game `game_gunfire_slayers` into Supabase project `pqlywqqkdawrpxabnfmt`. Follow-up source synchronization applied the stat and sensitivity fixes. Final database readback confirmed published=true and code length 20,476 characters.
- Gameplay: stylized neon arena, fictional energy bolts, training bots, 3-minute survival matches, rounds, shields, kill streaks, desktop controls and mobile touch controls (left movement pad, right aim pad and fire button).
- Settings: horizontal and vertical pointer sensitivity (0.5x–2.0x, moderate 1.0x default); smart aim assist optional and OFF by default.
- Cloud persistence uses existing host messaging (`devhub:load`, `devhub:save`, `devhub:reset`, `devhub:force-save`) and existing per-player save table. Career eliminations are accumulated during play; playtime is accumulated in the same live snapshot. No schema migration or player-data deletion was performed.
- Validation performed: inline game JavaScript syntax check passed; database row/source readback passed. No real player save data was modified by tests.
- Not verified: actual desktop/mobile browser gameplay, bot balance, touch UX, autosave roundtrip, separate-user isolation, force save, admin reset while running, or website deployment/cache refresh. No multiplayer functionality is included.


## 2026-11-28 — Gunfire Slayers opening difficulty adjustment

- User screenshot showed match ending at 00:05 with zero eliminations. Updated the live published game source and backup `games/gunfire-slayers.html` in commit `208a7e3ac1740536fc90bcfd4de11f09e6135d95`.
- Opening match now spawns two bots instead of five; additional bots arrive less frequently; bots move more slowly; their attacks wait for the first five seconds, have longer intervals, slower projectiles and lower damage. Mobile FIRE supports hold-to-repeat.
- Validation: inline JavaScript syntax passed; Supabase readback confirmed the published row and updated source. Actual device gameplay and difficulty balance remain unverified.


## 2026-11-28 — Gunfire Slayers nonresponsive overlay fix

- Investigated user screenshot showing result panel stuck with nonresponsive buttons. Root cause: `.overlay { display:grid }` overrode browser's default hidden-attribute styling, leaving every supposedly hidden overlay visible and stacked; the later result overlay covered the earlier menu and controls.
- Added `.overlay[hidden]{display:none!important}` to `games/gunfire-slayers.html`, committed as `251b7cf0f6adb9669e161bcd58e15c74da24a6eb`, and synchronized the published Supabase game source. JavaScript syntax passed and DB readback confirmed published row.
- Browser/mobile button tap verification remains pending.


## 2026-11-28 — Gunfire Slayers first-person rebuild

- User requested first-person gameplay and a substantially higher-quality visual presentation. Rebuilt `games/gunfire-slayers.html` as a ray-cast first-person sci-fi arena with perspective walls/floor, depth-tested bot sprites, first-person energy-pulse device model, crosshair, HUD and firing effects.
- Desktop controls: WASD/arrows, pointer-lock mouse look, click/Space fire. Mobile controls: movement stick, look stick and hold-to-fire PULSE button.
- Preserved stable game ID, cloud-save host message protocol, career-stat data shape, sensitivity and aim-assist settings. No migration or player-data modification.
- Fictional sci-fi energy equipment only; not a real-world firearm replica.
- Commit `4b9239690353684c32c2c6f546505368c325394b`. Inline JS syntax check passed. Supabase readback confirmed `game_gunfire_slayers` remains published with 20,617-character source.
- No real browser or device playtest has been performed. Pointer lock, touch controls, visual fidelity, performance, save roundtrip and live deployment/cache behavior remain to be checked.


## 2026-11-28 — Gunfire Slayers availability hotfix
- Investigated report that nearly all buttons were unresponsive. The Play button was explicitly disabled in the cloud-load failure handler; `start()` also refused to begin unless cloud loading had succeeded. Thus a save-service timeout could make the main gameplay action unusable.
- Changed failure behavior to keep Play enabled in local-only mode, prevent cloud writes until a valid load/generation exists, and stop automatic load retries after local play starts so a late response cannot overwrite in-session stats.
- Commit `adfb2652f01f5cf443a1bb72a11f83c31a97abec`. Inline JavaScript syntax validation passed. Published Supabase row readback: `published=true`, source length 20,903 characters.
- Not yet verified on a real browser/device. This hotfix does not establish that every control works or that cloud saves work; local-only progress is session-only.


## 2026-11-28 — Additional game language modes

- Added language selection to the existing per-game editing-code screen: legacy HTML/CSS/JavaScript, JavaScript, TypeScript, Python, and experimental Lua.
- JavaScript, TypeScript and Python source is wrapped into a sandboxed HTML game document; TypeScript transpiles in the game iframe, Python runs with Pyodide, and Lua uses Fengari Web. Original language/source is embedded as editor metadata so reopening the editor restores the selected language and source.
- Preserved the existing per-game edit-code RPC, game ID, published-game update path, iframe sandbox, and host-managed save bridge. No database migration or player-save changes.
- Existing 200,000-character RPC/source limit remains. The Supabase project is on the Free plan and has a 50 MB per-file upload cap; the requested 1 GB per-game package support is not enabled. A proper package upload/storage redesign and plan upgrade are still needed.
- Commits: `d2437bfd4b4673b7739f1f28436896a6526ace12`, `f4ec178ab67dc3aaf72c2aa1a646886c7c59edc8`, `fa89a44740a372b4f79871675292905585ac6252`, `d9908eaeb6ec648b327413a73bfa6da25d0e664b`.
- Validation performed: generated source/metadata round-trip checks for all four new language formats; generated inline JavaScript syntax checks passed for JavaScript, TypeScript and Python wrappers; current index inline-script syntax scan found no errors. Lua runtime execution, CDN availability, full browser gameplay, autosave roundtrip and live deployment/cache refresh were not tested.


## 2026-11-28 — Player account sign-in investigation (incomplete)
- User requirements: unique username (3–15 characters) and numeric passcode (5–15 digits), with Sign In / Sign Out and cross-device access.
- Inspected the current player identity flow. The site creates anonymous Supabase Auth users and persists their refresh session in browser localStorage; this explains why a new device receives a different player identity.
- Designed an in-place account-claim flow so a current anonymous Auth user keeps the same UUID, existing player profile, and all `player_game_data` rows. Username is normalized case-insensitively and mapped to a synthetic Auth email; passcodes are submitted only to Supabase Auth and are not stored in application tables or source.
- Added server-side function source at `supabase/functions/claim-player-account/index.ts` in commit `e9d36c08f437c10aa1920d665c77ef926a8c3e31`. Deployment to the Supabase project was blocked by the tool safety checks. No Edge Function is active, and no frontend account UI or auth behavior has been changed.
- No database schema, Auth settings, player profiles, or player save rows were changed. No live player data was modified.
- Tests: source inspection only. No account registration, login, logout, cross-device restore, or browser test has been performed.
- Blocker / next step: make the account-claim function deployable through an approved path, then wire the UI and test registration of an existing guest account, sign out/in on a second browser, and verify the same UUID and saved-game rows remain accessible.
- Security note: numeric-only passcodes are weaker than conventional passwords, especially at the 5-digit minimum. Supabase Auth should enforce its login rate limits; encourage players to choose 8–15 digits where possible.


## 2026-11-28 — Shared player account implementation
- Main frontend commit: e8d2318692f73360a0ad2f6305ef40bbb3674297. Supabase migrations add_shared_player_accounts and preserve_reset_counts_for_shared_accounts applied to project pqlywqqkdawrpxabnfmt.
- Added private bcrypt-hashed shared account credentials and member-to-owner mappings. Public authenticated RPCs support create/update, join, leave, account-state lookup and progress load. Five incorrect password attempts lock the username for 15 minutes.
- Updated the generation-aware save helper to write to the resolved shared owner; progress loads now use a matching owner-aware RPC. Updated admin reset to resolve member IDs to the shared owner and preserve deletion counts.
- Added shared account username/password fields and create/join/leave controls to Settings → Profile. The profile header can display the shared account name. A member leaving returns to their own identity and existing saves. A member saving a nickname leaves the shared account first.
- No existing player profiles or player save rows were migrated, modified or deleted. The previous anonymous auth identity system remains underneath; shared account access is layered on it.
- Tests: migrations applied successfully; database catalog/security checks passed (private RLS enabled, direct hash-table reads denied to anon/authenticated, bcrypt hash verification passed, five public RPCs found, save helper confirmed to resolve shared owner); static frontend checks passed (controls and RPC calls present, direct progress SELECTs removed).
- Not tested: actual browser JavaScript execution, two-browser account creation/join/leave, real gameplay save/load, owner/member nickname changes, reset with shared members, mobile layout, or live Pages rendering. No disposable accounts or player save rows were created/changed.
- Caveats: 5–15 digit numeric passwords are weaker than normal passwords; use 12–15 digits. Failed attempts are throttled per username for 15 minutes after five failures. No password recovery exists. Browser testing is still required.

- Follow-up migrations added owner-only shared-account rename and refined admin reset: resetting a joined member resets the shared owner’s save data but preserves that member’s own pre-existing personal save rows. This avoids deleting their separate saves when they leave later.


## 2026-11-28 — Remove game Access Code and restore admin Edit
- Removed the **Access Code** control from the admin manager and removed the access-code prompt from game launch. Published games now open without an access code; the prior access-code records are retained but ignored.
- Kept **Set Edit Code** as the sole per-game code setting. Players continue to enter that code through the game's **Edit Code** button to retrieve and update source.
- Restored an administrator **Edit** button on each game card while the Admin Panel is unlocked. Added `public.admin_get_game_source(text)` and `public.admin_update_game_content(text,text,text)`; both are restricted to authenticated callers and verify the designated admin UUID inside the server-side private helper before reading/updating source.
- Updated `private.get_game_source(text,text)` to return published source without checking legacy game access-code records. No game IDs, publication metadata, or player save rows were changed.
- Supabase migration `remove_game_access_codes_and_restore_admin_editor` applied successfully. Frontend commits: `295201fbd894c787048cea9d260088cd3c718ad0` and cleanup `996351f90b8c165dc14eff77172e3d3855afe810`.
- Verification follow-up: restricted EXECUTE on both private admin editor helpers from PUBLIC/anon/authenticated; only the public authenticated wrappers can reach them, and the helpers check the administrator UUID. Catalog verification confirmed anon cannot execute the admin RPCs, authenticated can call the wrappers, and the private admin helpers are not directly callable. Static frontend checks confirmed Access Code button/prompt and old manager handler are absent, while Set Edit Code, player Edit Code, admin Edit, and admin read/write RPC calls are present. GitHub Pages build #210 completed successfully.
- Not yet verified: real browser launch without prompt, player edit-code unlock/save, admin direct edit/save, or live browser rendering.

## 2026-11-28 — User Data sign-in, shared connections, and live presence
- Added private player_presence storage with RLS and no direct client table grants. Added heartbeat_player_presence() which records only auth.uid() and admin_list_player_status() which checks the designated admin UUID before returning each profile's signed-in state, shared-account connection count, and current-viewing flag.
- Frontend sends a heartbeat immediately and every 30 seconds; visibility returning triggers another heartbeat. The User Data panel displays Signed in / Signed out, shared-account connection count, and Viewing website now / Not viewing website. It refreshes every 15 seconds while open.
- Migration add_user_presence_and_admin_account_status applied successfully. SQL status RPC executed under the admin identity and returned six existing profiles with expected fields. Verified anon EXECUTE is false for both RPCs and authenticated EXECUTE is true; admin-list RPC performs its own UUID check. No player profiles or game-save rows were modified.
- Supabase Security Advisor flagged the new private presence table as RLS-enabled with no policies (expected because access is through the restricted RPC only), and flagged authenticated SECURITY DEFINER RPC wrappers (expected; the list RPC checks the admin UUID and heartbeat derives identity from auth.uid()). Other existing advisor findings remain outside this change.
- Not yet browser-tested: multi-device connection counts, heartbeat freshness after closing/sleeping a tab, live list refresh, and mobile layout.


## 2026-11-28 — Show player names in User Data

- Updated public.admin_list_player_status() to return a display_name in addition to sign-in, connection-count and presence fields. Shared-account members use the shared account username; other signed-in users use their profile nickname when available.
- Updated Game Manager → User Data to display “Signed in as [name]” and the shared-account connection count when applicable. Signed-out identities remain labeled Signed out.
- Applied Supabase migration add_player_name_to_admin_status. Verified the live schema exposes the nickname column and shared-account username source; the new function preserves its server-side administrator UUID check. No profile, membership or save rows were changed.
- Not yet browser-tested: visual rendering, two devices joined to one shared account, and live refresh.


## 2026-11-28 — Site-wide live announcements

- Added the Admin Panel → Game Manager → Announcements tab with a 500-character composer, Send to Everyone, and Clear Announcement actions.
- Added a large persistent banner below the site header. All open pages subscribe to Supabase Realtime Postgres Changes; the current announcement is fetched on startup, and a 5-second REST polling fallback is used if Realtime cannot stay connected.
- Applied migration add_live_site_announcements: public.site_announcements is RLS-enabled, readable by anon/authenticated, direct writes are revoked, and the table is included in supabase_realtime publication. public.admin_set_site_announcement(text) checks the designated admin UUID and is not executable by anon.
- SQL verification confirmed table/publication presence, read-only table grants, anon RPC denial, and authenticated RPC execution grant. A simulated non-admin RPC call was rejected. The active announcement table was empty after verification; no player profiles or game saves were modified.
- Not yet browser-tested: real-time delivery across multiple open browsers, initial display, clearing/replacing announcements, reconnect/fallback, and mobile layout.


## 2026-11-28 — Admin Panel reorganization and secondary admins

- Renamed the unlocked Game Access navigation tab to Admin Panel. Moved Manage Locks and Lock Admin into the Admin Panel header and added an Admin Panel sub-tab for administrator account management.
- Applied migrations for private.site_admins, private.is_site_admin(), primary-admin-only add/list/remove RPCs, shared admin checks across admin RPCs and RLS policies, and a boolean access-check RPC for frontend auto-unlock.
- The primary admin can add/remove existing players by 15-digit Account ID. The server resolves the ID to auth.users UUID and records it in the private allowlist; the client never gets direct allowlist table access. Secondary admins cannot manage the allowlist.
- Added per-browser Auto Panel Sign-In preference. With it enabled, page refresh checks the current authenticated identity against the database allowlist. With it disabled, the approved identity can manually unlock the panel.
- SQL verification: primary administrator exists in the allowlist; anon cannot read private.site_admins or execute the access-check RPC; authenticated can execute the boolean access-check RPC. No player saves or profile data were changed by this feature.
- Not yet browser-tested: adding/removing IDs, automatic unlock after refresh, toggle off/manual unlock, revocation behavior, secondary-admin permissions, and mobile layout.
- Follow-up: persisted the admin Auth refresh session only when Auto Panel Sign-In is enabled, restore/refresh it on page load, and clear it when the toggle is disabled. This keeps the admin login separate from the player's save identity.


## 2026-11-28 — Public Information page and Admin Panel editor

- Added a public Information tab/page with persistent text content loaded from Supabase. The display uses `textContent` and preserves newlines; content is not interpreted as HTML.
- Added Admin Panel → Information with a 20,000-character editor, character counter, publish action, and reload-saved-version action. Public content refreshes every 15 seconds.
- Added Information Tab to Manage Locks with lock/unlock, timed lock, global disable, visitor overlay and countdown. Seeded the new shared lock row as unlocked; existing URL Runner and Games lock values were not changed.
- Applied Supabase migration `add_site_information`: RLS enabled; anon/authenticated SELECT only; direct INSERT/UPDATE revoked; authenticated-only public `admin_set_site_information(text)` is SECURITY INVOKER and delegates to a non-exposed private SECURITY DEFINER helper that verifies `auth.uid()` and `private.is_site_admin()`.
- SQL verification: all three lock rows exist; information row is empty; anon and authenticated can SELECT; anon/authenticated cannot INSERT; authenticated cannot UPDATE directly; anon cannot execute the admin RPC; authenticated can execute it. A simulated non-admin write was rejected. A primary-admin write/read test passed inside a transaction and was rolled back, leaving the production content empty.
- Static verification: both inline JavaScript blocks compiled successfully in V8; all required nav/page/editor/lock hooks are present; no duplicate HTML IDs were found.
- Not yet browser-tested: public and admin page visual layout, publishing from an actual admin session, refresh across already-open browsers, lock/timer flows, mobile responsiveness, or served GitHub Pages deployment. No player profiles, game saves, or announcement rows were modified.

- Follow-up security hardening: the public Information RPC is SECURITY INVOKER and delegates to a non-exposed private SECURITY DEFINER helper with explicit authenticated-user and site-admin checks. Supabase Advisor no longer reports the Information RPC as a public-schema SECURITY DEFINER function; remaining notices are for pre-existing project functions.


## 2026-11-28 — Add one empty game slot

- Branch: main.
- User explicitly approved the change being made directly on main, with awareness that the website may publish automatically.
- Added one dashed-border **Empty Game Slot** placeholder card at the end of the Games grid. It is also rendered when there are no published games.
- The placeholder is UI-only. No database game row, game ID, player save, existing game, or lock setting was created or modified.
- Commit: 2a967d549d776d7cb2d4f00ef68c1289e4e3915f.
- Validation: implementation committed; source read-back and syntax checks to be completed. No interactive browser or mobile test was available.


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


## 2026-11-28 — GTA Playground / Vice Horizon Kenney vehicle selection (development only)

- User clarified that “Vice Horizon” is the GTA PLAYGROUND game. Database lookup confirmed `games.id = game_neon_dodge`, title `GTA PLAYGROUND`; the HTML title is `VICE HORIZON: NEON DRIVE`.
- Read the existing game source from Supabase without writing to it. Added a separate copy at `games/gta-playground-vice-horizon.html` on `development` only.
- Added Garage UI, `G` shortcut, Escape close, 22 Kenney vehicle choices, GLTFLoader + JSZip archive loading, in-memory embedding of the shared GLB colormap texture, and a procedural backup vehicle if model loading fails.
- Added selected vehicle ID to the existing autosave snapshot and restore path. Existing cloud save protocol and game ID are preserved in the development copy.
- Source commit: `728bd0344e86fce6e64895d6d078df628a55c91d`. Texture-loader fix commit: `452dbd0de02676930ee63445ebf23b27743dad59`.
- Verification: read committed file back from `development`; inline JavaScript syntax passed; no duplicate HTML IDs; expected cloud-save hooks and selected-car snapshot field are present.
- Browser/runtime tests were not available. Kenney cross-origin archive access, model rendering, controls, mobile layout, and selected-car cloud restore remain unverified. The uploaded kit is Kenney Car Kit 3.1 and includes a CC0 1.0 license.
- No Supabase row/source, player save, other game, `main` branch, or deployment was changed. Next step: browser-preview this development copy and resolve any asset CORS/render issues before requesting permission for live application.


## 2026-11-28 — Shared contributor tracking
Contributor: Hayley (ChatGPT-assisted). Target: documentation on main and development.

Record the directing contributor (Hayley, Hunter, both, or Unverified) on all future work, with target branch or shared Supabase, actual test results and next steps. Historical work is attributed only where confirmed; unlabeled older entries are unverified. Read the authoritative logs on main before resuming work on either branch. No application code or database changes in this documentation update.


## 2026-11-29 — URL Runner YouTube embed fix (development only)
- Contributor: Hunter (ChatGPT-assisted). Target: `development` branch; no merge or deployment.
- Updated `index.html` URL Runner so standard YouTube watch links, youtu.be short links, Shorts, live links, embed links, and playlist URLs are converted to YouTube's official privacy-enhanced `youtube-nocookie.com` embed player. Other website URLs continue loading unchanged.
- Added the iframe permissions needed for normal YouTube playback (encrypted media, picture-in-picture, fullscreen, and related features) and clarified that owner-disabled embeds, age/account/region restrictions, and other sites' frame policies may still require opening a new tab. No proxy or restriction bypass was added.
- Verification: read the updated file back from GitHub; JavaScript syntax checks passed for both inline scripts; five URL-conversion cases passed (watch, youtu.be, Shorts, live, playlist); non-YouTube URLs correctly remain unconverted.
- Not verified: actual playback in a real browser, videos that disallow embedding, school/network filtering, and mobile layout. No main-branch application code, Supabase data, player data, or deployment was changed.
- Next: preview on the development branch and test a public embeddable YouTube video plus a video that disallows embedding. Only merge/deploy after explicit approval.


## 2026-11-29 — Restore game descriptions in both editors
- Contributor: Hunter (ChatGPT-assisted). Target: `development` branch only.
- Added a **Game Description** field (2,000-character limit) to the shared editor modal used by both Admin Edit and per-game Edit Code. Existing description text is prefilled; saving updates the in-memory Games Library entry so the card refreshes after the server confirms the change.
- Added `database/restore_game_description_editors.sql` with separate server-side update functions: admin updates require `private.is_site_admin()`; per-game updates require a signed-in player and a valid game-specific edit code. The SQL has not been applied to Supabase yet.
- Commits: frontend `48bf46cac893b3579b40687a126bf26463b987b7`; SQL script `7d29bf099ecd2a759b5158339da846f167136334`.
- Verification: fetched the committed frontend back from GitHub; both executable inline JavaScript blocks passed syntax compilation; no duplicate HTML IDs; confirmed the field and both RPC call paths are present.
- Not verified: browser behavior, database RPC execution, description persistence, or card refresh in a live browser. No Supabase changes, player data changes, main-branch application changes, merge, or deployment were made.
- Next: apply the SQL after approval, test Admin Editor and Edit Code flows, then request permission before merge/deployment.


## 2026-11-29 — Visitor game problem reports (development only)

- Contributor: Hunter (ChatGPT-assisted). Target: `development` branch; shared Supabase migration prepared but not applied.
- Added a public **Report Problem** button on the Games tab. Visitors can select an available game and submit a plain-text description limited to 300 characters; the game ID/title are stored with the report.
- Added **Admin Panel → Problem Reports**, which loads the 100 most recent reports for authorized administrators. Report content is rendered as text, not HTML.
- Added `database/game_problem_reports.sql` with RLS enabled, authenticated visitor INSERT access (the site creates anonymous Auth sessions), and SELECT access restricted by `private.is_site_admin()`. No public report-reading, update, or delete permission is granted. Reports are not tied by foreign key to games, so deleting a game will not erase its reports.
- Verification: development `index.html` read back from GitHub; both executable inline JavaScript blocks passed V8 syntax compilation; no duplicate HTML IDs; static checks confirmed the public entry point, 300-character validation, submit endpoint, and admin-only loading guard. Live database table/policies were not changed or applied. Browser submission/admin viewing not tested.
- Blocker: the shared Supabase schema is production data infrastructure. The SQL migration is prepared but requires explicit approval before application. The frontend is on `development` only; main/live deployment has not been changed.
- Next: obtain approval to apply the migration to shared Supabase, test visitor submission and admin-only viewing, then request separate approval before merging/deploying.


## 2026-12-03 — Admin code gate and additional administrator

- Contributor: Hunter (ChatGPT-assisted). Target: `development` frontend and shared Supabase project `pqlywqqkdawrpxabnfmt`.
- Replaced the manual Admin Panel email/password form with one access-code field. The requested code is checked by the frontend, then the current signed-in player session must still pass the server-side `check_site_admin_access` allowlist RPC before any admin controls unlock. The code alone never grants admin privileges.
- Manual unlock now always opens the code prompt. The existing Auto Panel Sign-In preference and server-verified allowlist refresh flow remain intact. The existing primary-admin-only add/remove-admin management restriction remains intact.
- Added public Account ID `100000000000030` to `private.site_admins`, linked to its existing profile/Auth UUID. No player profile, game save, or other player data was changed.
- Verification: fetched the updated `index.html` back from GitHub; both executable inline JavaScript blocks passed V8 syntax compilation; no duplicate HTML IDs; confirmed the email field is gone and the code gate calls the server allowlist check. Read back the new administrator row from Supabase.
- Not verified: real browser unlock, refresh/auto-unlock, and secondary-admin permissions in a live browser. The shared code is visible in public frontend source and is only an extra prompt; the server-side account allowlist remains the actual authorization control.
- Blocker/next step: test from the browser session for Account ID `100000000000030`, then test a non-admin account is rejected. This change is on `development` only; no merge or deployment was performed.

- Follow-up verification: simulated the new administrator's authenticated UUID against `public.check_site_admin_access()`; it returned `true`. A separate non-admin profile returned `false`. Both checks ran in rolled-back transactions and changed no player data.


## 2026-12-03 — Emergency Admin Panel auto-sign-in lock fix

- Contributor: Hunter (ChatGPT-assisted). Target: `development` branch only.
- Fixed the Auto Panel Sign-In checkbox handler so turning it off immediately deletes the saved admin refresh session, clears the in-memory admin session, locks admin controls, refreshes visibility/tab locks, and displays a confirmation.
- When auto sign-in is off at startup, any leftover saved admin session is cleared.
- Fixed manual code verification so it obtains the visitor session directly instead of calling `ensureVisitor()`; this prevents the auto-sign-in side effect from unlocking the panel before the manual code/allowlist check finishes.
- The manual path still requires the server-side `check_site_admin_access` RPC to return true. No database/player data changed.
- Verification: fetched updated file from GitHub; both executable inline JavaScript blocks passed V8 syntax compilation; no duplicate HTML IDs; static checks confirmed immediate lock behavior, manual path avoids `ensureVisitor()`, and server allowlist check remains required.
- Not verified: live browser behavior. This is development-only; main/live deployment was not changed.
- Next: browser-test checkbox-off immediate lock, incorrect code rejection, approved account access, and non-admin rejection. Do not merge/deploy without explicit approval.


## 2026-12-03 — Require admin code on every Admin Panel entry

- Contributor: Hunter (ChatGPT-assisted). Target: development. Commit: `df98490b077e7c0175af20c57223602f22d75964`.
- Changes: removed automatic admin session restoration and identity-triggered auto-unlock. Every Admin Panel navigation now opens the code prompt; opening that prompt clears any existing in-memory admin unlock and removes any persisted admin session. After the code is accepted, the existing authenticated identity must still pass the server-side administrator allowlist RPC. This applies to the primary administrator too. Auto sign-in is disabled in code and the UI toggle is now a disabled explanatory indicator.
- Shared Supabase: no database, permissions, or player data changed.
- Tests: both executable inline JavaScript blocks passed syntax compilation; static assertions confirmed the auto-restore path is absent, opening the prompt revokes an existing unlock, and manager navigation cannot bypass the code prompt.
- Blockers / unverified: no interactive browser test; live/main deployment not performed.
- Next step: browser-test allowlisted and non-allowlisted identities, incorrect/correct code, and repeated panel entry. Obtain explicit deployment approval.

## 2026-12-04 — Shared access startup message
- Replaced the misleading “Checking shared access” lock-overlay text with a clear unavailable-status message when the shared lock state cannot be verified.
- Kept the fail-closed shared-lock behavior and administrator-enforced tab locks intact; no access checks were removed.
