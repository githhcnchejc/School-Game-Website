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

## Clicker cloud persistence — 2026-11-28
Contributor: Hayley (ChatGPT-assisted). Target: shared Supabase.

Updated published game `clicker_mx111eko` directly in Hunter's shared Supabase games table; no GitHub application code changes or Pages deployment. The existing game layout and financial mechanics are unchanged. Embedded game now loads before accepting progress, saves changed snapshots every 5 seconds through devhub:save with generation, supports toolbar Force Save, handles admin reset and stale generation, and checks generation periodically when idle. Snapshot includes cash, invested principal, profits, total earned, work count, unlocked/equipped careers, businesses and upgrades. Standalone local save and manual JSON export/import retained. Verified stored game contains load/save/force/reset handlers; zero Clicker save rows at verification. Browser tests pending (earn cash, force save, reopen same-origin tab, reset disposable player). Both main and development use the same live Supabase games table; this game update is immediately available when reopened. No other games modified.


## 2026-11-28 — Shared contributor tracking
Contributor: Hayley (ChatGPT-assisted). Target: documentation on main and development.

Record the directing contributor (Hayley, Hunter, both, or Unverified) on all future work, with target branch or shared Supabase, actual test results and next steps. Historical work is attributed only where confirmed; unlabeled older entries are unverified. Read the authoritative logs on main before resuming work on either branch. No application code or database changes in this documentation update.


## 2026-11-28 — Clicker career balance adjustment

- Contributor: Hunter (ChatGPT-assisted). Target: shared Supabase project `pqlywqqkdawrpxabnfmt`, game `clicker_mx111eko`.
- Updated live Clicker source: all nine job payouts are now 20% of their previous amounts; all eight paid career unlock prices are 2.5x their previous amounts (+150%). Burger Flipper remains free.
- New payouts: $288, $1,520, $6,720, $28,000, $136,000, $768,000, $4,480,000, $25,600,000 and $160,000,000, in career order.
- New unlock prices: $0, $450,000, $2,125,000, $8,750,000, $37,500,000, $200,000,000, $1,125,000,000, $6,250,000,000 and $37,500,000,000, in career order.
- Tests: live row readback confirmed all nine updated job definitions, representative old values absent, and the source-update timestamp advanced. No schema change, player-save modification, or reset. Browser gameplay and cloud-save regression remain untested.
- Next: verify the live career UI and payout/unlock behavior in a browser; do not reset player data.


## 2026-11-28 — Clicker Investments card reordered

- Contributor: Hunter (ChatGPT-assisted). Target: shared Supabase project, game `clicker_mx111eko`.
- Moved the complete **Invest Cash** panel above the three investment summary cards so the input and investment buttons appear first.
- Kept all investment calculations, return behavior, withdrawal behavior, source game ID, and cloud-save code unchanged.
- Verification: SQL read-back confirms `Invest Cash` appears at source position 6309, before `Invested Principal` at 6915, `Total Profit Earned` at 7041, and `Current Return Rate` at 7176. Source length is 23,377 characters.
- Browser/mobile visual test and investment-action/cloud-save regression were not run. No player save rows or schema were modified.
- Next: reload Clicker and visually verify the new mobile layout and investment actions.


## 2026-11-28 — Clicker 300-upgrade expansion

- Contributor: Hunter (ChatGPT-assisted). Target: shared Supabase game source, `clicker_mx111eko`.
- Replaced the four-item visible upgrade catalog with 300 unique generated upgrades priced from $15,000 to $1 trillion using a smooth geometric price curve.
- Upgrade categories (60 each): career pay +2% per purchase; business income +2%; investment return +0.025 percentage points per 30 seconds; global income +0.5%; business purchase cost -0.25% (50% discount cap).
- Retained the original four legacy upgrade IDs and their original effects for save compatibility. Existing cloud snapshot/restore path continues to store purchased upgrade IDs in the existing upgrades object; no new tables or columns.
- Verification: live source read-back confirmed catalog/effect/restore hooks and replacement of old paycheck logic. SQL-generated price/category check returned 300 total, $15,000 minimum, $1,000,000,000,000 maximum, and exactly 60 upgrades per category. Source length 24,796 characters; source timestamp 2026-11-29 02:55:18 UTC.
- Not tested: browser rendering, actual purchases, progression balance, save/reload, or mobile layout. No player save rows or schema changed.
- Next: browser-test buying an upgrade, confirming its effect and persistence after reload; inspect the 300-card mobile layout.


## 2026-11-28 — Clicker high-tier upgrade rebalance

- Contributor: Hunter (ChatGPT-assisted). Target: shared Supabase game source, `clicker_mx111eko`.
- Rebalanced all 300 upgrades using a quadratic power curve `1 + (index / 30)^2`, tied to the existing ascending $15,000–$1T price progression. This makes most upgrades above $1M meaningfully stronger and the highest-tier purchases dramatically stronger.
- Effect strengths scale by category: career pay, business income, investment return percentage points per 30 seconds, global income, and business purchase discounts. Business discounts are capped at 90%.
- Upgrade descriptions show each item's actual scaled effect. Existing four legacy upgrade flags/effects and cloud save IDs remain supported.
- Verification: live source read-back confirms scaled catalog power, effect summation, updated descriptions, discount cap, and legacy save compatibility. Browser rendering, purchase/effect checks, economic balance, and cloud persistence regression not run. No player save rows or schema changed.
- Next: browser-test the $1M+ upgrades and verify purchase persistence after reload.


## 2026-11-28 — Clicker 300-career expansion

- Contributor: Hunter (ChatGPT-assisted). Target: shared Supabase game source, `clicker_mx111eko`.
- Added 300 new career entries (309 total) with unlock prices geometrically distributed from $500,000 to $1 quadrillion.
- Created 300 unique names from 30 industry groups × 10 professional roles. Each new career pays 0.4% of its unlock price per work click: $2,000–$4 trillion before career/global bonuses.
- Left all nine existing careers in their original positions, preserving saved owned/equipped job indices. Existing unlock, equip, render, snapshot and restore code continues to reference the expanded `jobs` array; no cloud-save schema change.
- Verification: source read-back confirms starter + generated catalog and existing unlock/render/restore hooks. Independent SQL calculation returned 300 new careers, 300 unique names, $500,000 minimum unlock, $1,000,000,000,000,000 maximum, and $2,000–$4,000,000,000,000 paycheck range. Browser rendering, unlock/equip, payout and cloud-save regression not run. No player save rows/schema modified.
- Next: browser-test the Careers page, new unlock and work payout, then verify save/reload.


## 2026-11-28 — Clicker career price/payout ordering fix

- Contributor: Hunter (ChatGPT-assisted). Target: shared Supabase game source, `clicker_mx111eko`.
- Career cards now render in ascending unlock-price order (payout as secondary sort) without changing their underlying array indices, so existing owned/equipped job IDs remain valid.
- All paid jobs now use a consistent payout formula of 0.4% of unlock cost, rounded; the free starter career remains $288. This corrects mismatched payout progression between the original starter jobs and the 300 generated jobs.
- Verification: source read-back confirms sort and payout formula; SQL sample confirms payouts do not decrease as prices rise. Browser display, unlock/equip, and cloud-save regression not tested. No player saves or schema modified.
- Next: visually verify career order and test an unlock/equip/save/reload in browser.


## 2026-11-28 — Clicker per-career payout upgrades

- Contributor: Hunter (ChatGPT-assisted). Target: shared Supabase project `pqlywqqkdawrpxabnfmt`, game `clicker_mx111eko`.
- Added repeatable payout upgrades for each unlocked career. Every level increases that career's base paycheck by 10%; the equipped career's display and Work Job calculation both use the upgraded payout.
- Upgrade level 1 costs 25% of the career's original unlock price. Each following level costs 1.18 times the previous level. The free Burger Flipper uses a $1,000 minimum first-upgrade cost.
- Added `jobUpgrades` to default state and cloud snapshot/restore. Missing values in older saves safely restore as zero; existing career indices and other save fields remain unchanged.
- Verification: read back live source and confirmed price/payout formulas, purchase button, equipped payout display, actual work payout, and snapshot/restore hooks. JavaScript syntax compilation passed. Example: a $1,000,000 career costs $250,000 then $295,000; three levels yield +30% base pay. No player save rows or schema were changed.
- Browser UI, purchase, actual payout, and cloud persistence after reload remain untested.
- Next: reload Clicker, buy an upgrade for an owned career, use Work Job, and confirm the upgrade persists after reload.


## 2026-11-28 — Clicker investment return increased to 3%

- Contributor: Hunter (ChatGPT-assisted). Target: shared Supabase project `pqlywqqkdawrpxabnfmt`, game `clicker_mx111eko`.
- Updated the base investment return from 1% to 3% every 30 seconds. Existing Strategy legacy upgrade now yields 4.5% total (50% above base); investment-category upgrades continue adding their existing percentage-point bonuses.
- Verification: SQL read-back confirms the new formula is present and the former 1% formula is absent. No player save rows, database schema, or other games were changed.
- Not tested: browser display, real investment tick earnings, and cloud save/reload regression.
- Next: reload Clicker and verify the 3% return and earnings in-game.


## 2026-11-28 — Clicker continuous investment payout clarification

- Contributor: Hunter (ChatGPT-assisted). Target: shared Supabase game `clicker_mx111eko`.
- Clarified the investment mechanic: the 3% rate is accrued as tiny increments on the existing approximately 1 ms game tick, rather than paid as a single lump sum every 30 seconds. The 30-second period is the rate reference window. Updated both initial and live dashboard wording to say payouts are continuous.
- Verification: SQL read-back confirms the 1 ms game tick remains enabled and both dashboard labels were updated. No player save rows or schema changed. Browser timing/visual verification remains pending.
- Next: reload Clicker and verify the cash balance rises continuously while invested funds remain.


## 2026-11-28 — Clicker adds 2,000 businesses

- Contributor: Hunter (ChatGPT-assisted). Target: shared Supabase project `pqlywqqkdawrpxabnfmt`, game `clicker_mx111eko`.
- Added 2,000 generated business types across 50 industries and 40 business models, in addition to the original eight businesses (2,008 total).
- New business prices follow a geometric progression from $1 to $1 octillion (10^27, U.S. short scale). Each generated business earns passive income equal to 0.05% of its purchase price per second before existing business/global bonuses.
- Business cards display in ascending price order without changing the underlying business indices. Existing eight business definitions and save indices remain unchanged; old save arrays safely default new business counts to zero through the existing restore mapping.
- Updated the Businesses page description and show small passive-income amounts with precision. No new tables, schema changes, player save rows, or other games were modified.
- Verification: live source updated and returned the expected Clicker row with source length 29,174 characters. The catalog formula has 2,000 entries, 50 × 40 distinct industry/model combinations, and exact $1 / $1e27 endpoints by construction. Browser rendering, purchases, passive income, mobile layout, and cloud save/reload regression remain untested.
- Next: reload Clicker → Businesses and test the low-cost and high-tier cards, a purchase, passive income, and save/reload without resetting player progress.


## 2026-11-28 — Clicker business payout and scale correction

- Contributor: Hunter (ChatGPT-assisted). Target: shared Supabase project `pqlywqqkdawrpxabnfmt`, game `clicker_mx111eko`.
- Increased the generated-business price ceiling from $1 octillion (10^27) to $1 decillion (10^33, U.S. short scale).
- Increased generated-business base income from 0.1% to 1% of purchase price per second, with a $1/second minimum. The first generated business therefore earns $1/second; higher-priced businesses scale at 1% of purchase price per second before existing bonuses.
- Preserved the original eight businesses and all business indices, so existing ownership counts remain mapped to the same businesses. No player save rows, schema, or other games were changed.
- Verification: SQL read-back confirms the new decillion and payout formulas, absence of both old formulas, and retention of the existing cloud load/save hooks. Browser purchase, payout, mobile and cloud save/reload tests were not run.
- Next: reload Clicker → Businesses and verify the first card shows $1/second; test a purchase and a high-tier payout without resetting progress.


## 2026-11-28 — Clicker business catalog reduced to 800 total

- Contributor: Hunter (ChatGPT-assisted). Target: shared Supabase project pqlywqqkdawrpxabnfmt, game clicker_mx111eko.
- Reduced generated businesses from 2,000 to 792, for exactly 800 total including the original eight businesses. Preserved the original eight definitions and indices; generated businesses retain their existing order and save-index mapping.
- Spread the same $1 to $1 decillion price range across 792 generated entries instead of 2,000, making the progression between businesses less crowded and harder to advance through. The generated-business payout remains 1% of purchase price per second, with a $1/second minimum.
- Updated the Businesses page description to say 792 additional business types and $1 to $1 Decillion. Existing business ownership counts, cloud snapshot/restore format, and load/save handlers are unchanged.
- Verification: SQL read-back confirmed 792 generated entries, 777 distinct rounded price points, exact $1 and $1e33 price endpoints, $1/second first payout, $1e31/second top payout, updated page text, and retained cloud load/save hooks. No player save rows, schema, or other games were changed.
- Browser purchase, progression, display, and cloud save/reload tests remain pending.
- Next: reload Clicker → Businesses and verify 800 total entries, the new price spacing, and purchases without resetting player progress.


## 2026-11-28 — Clicker business price/payout progression repair

- Contributor: Hunter (ChatGPT-assisted). Target: shared Supabase project pqlywqqkdawrpxabnfmt, game clicker_mx111eko.
- Fixed the generated-business progression mismatch: previously, price and income were calculated independently, allowing a business priced near $1 to show a much larger payout.
- The first ten generated business payouts now follow $1, $10, $30, $60, $100, $150, $250, $400, $600, and $1,000 per second. Later payouts scale geometrically up to $1e30/second.
- Each generated business purchase price is now exactly 1,000 times its base per-second income, giving the first generated business a $1,000 price for $1/second and preserving the $1e33 ($1 decillion) top price. Existing 1.2x repeat-purchase pricing and business/global upgrade multipliers remain active.
- Preserved the original eight businesses, all 792 generated-business indices, save format, and player progress. No player save rows, schema, or other games changed.
- Verification: SQL update/readback confirmed the linked price formula, requested payout tiers, updated $1,000–$1 decillion page description, and source length 29,318 characters. Browser purchase/payout display and cloud save/reload tests remain pending.
- Next: reload Clicker → Businesses and check the first generated cards and a later-tier purchase. Do not reset player progress.


## 2026-11-28 — Clicker business pricing linked to 25× income

- Contributor: Hunter (ChatGPT-assisted). Target: shared Supabase project `pqlywqqkdawrpxabnfmt`, game `clicker_mx111eko`.
- Set every business's base price to 25 times its base income per second. This applies to the original eight businesses and all 792 generated businesses; income values, catalog order, and save indices remain unchanged.
- Kept the existing 1.2× repeat-purchase formula, so each additional copy costs 20% more than the prior copy. Existing business discounts and income upgrades remain active.
- Updated the Businesses page description to show the new $25–$25 nonillion base-price range.
- Verification: SQL readback confirms 792 generated entries and 792 distinct income tiers, $1/sec → $25 first base price, $1e30/sec → $2.5e31 top base price, and repeat prices of $25, $30, then $36 for the first business. Cloud load/save hooks remain present. No player save rows, schema, or other games changed.
- Browser purchase/display and cloud save/reload tests remain pending.
- Next: reload Clicker → Businesses and test an early purchase and its next-copy price without resetting player progress.


## 2026-11-28 — Clicker global marketplace and bulk trading

- Contributor: Hunter (ChatGPT-assisted). Target: live shared Supabase project `pqlywqqkdawrpxabnfmt`, game `clicker_mx111eko`.
- Added a dedicated Marketplace page and navigation item to Clicker.
- Generated 10,000 unique entries from 10 categories, 10 base product families per category, and 100 variants per family. Product families include apples, bananas, iPhones, Tesla Model Y/Model 3 vehicles, electronics, furniture, home appliances, clothing, collectibles, tools, and sports equipment.
- Added six rarity levels, item search, category/rarity filters, price/rarity/name sorting, pagination, and a separate inventory view.
- Added estimated retail reference values and estimated worldwide quantities. Examples in the generated catalog total about 500 billion apples, 7 million Tesla Model Y vehicles, and 2.3 billion iPhones across their variants. Counts and prices are estimates, not exact live inventory figures.
- Added bulk trade sizes of 1, 100, 1,000, 10,000, 100,000, and 1,000,000. Buying is capped by current cash and remaining stock; selling is capped by inventory. Buying reduces remaining stock and raises local demand; selling replenishes stock and eases demand. Sales pay 92% of the current market price.
- Marketplace inventory and per-player market stock/demand are saved as fields in the existing version-1 Clicker cloud snapshot. Existing saves without marketplace fields remain valid. Owned inventory value is included in net worth.
- The simulation is per player to avoid adding shared global market tables or allowing one player's trading to change every other player's market. No player save rows, database schema, other games, or GitHub game source were changed.
- Verification: Supabase update returned the live Clicker row with source length 44,592 characters; subsequent read-back showed 44,603 characters. JavaScript syntax passed. Catalog runtime test returned 10,000 unique IDs and 10 categories; apple variant supply sums to 500,000,000,000, Tesla Model Y to 7,000,000, and bulk-size list is exact. Cloud snapshot/restore fields and net-worth inclusion verified.
- Not tested: actual browser rendering, buy/sell clicks, live price movement, mobile layout, marketplace performance, or cloud save/reload in a browser.
- Next: reload the live Clicker game and test 1/100/1,000/10,000/100,000/1,000,000 trades, affordability/stock caps, inventory value, and save/reload without resetting player data.


## 2026-11-28 — Clicker marketplace catalog redesign

- Contributor: Hunter (ChatGPT-assisted). Target: shared Supabase project `pqlywqqkdawrpxabnfmt`, game `clicker_mx111eko`.
- Replaced the repetitive 10-family × 100-variant visible marketplace with 10,000 distinct listings: 2,500 cars, 2,500 food products, 2,500 furniture items, and 2,500 other goods.
- Cars use 50 model families × 10 model years × 5 trim tiers. Food uses 50 product types × 5 treatments × 10 package sizes. Furniture uses 50 furniture types × 5 materials × 10 sizes. Other goods use 50 product families × 10 brands × 5 edition years.
- Approximate U.S. retail price baselines are used; these are estimates rather than 10,000 separately verified live quotes. A single banana is $0.22 and a bunch of about six is $3.
- Preserved legacy marketplace IDs 0–9,999 and appended the new catalog at IDs 10,000–19,999. Old inventory remains available in My Inventory. The version-1 save format, existing market state, bulk quantities, game ID, and cloud-save bridge were retained.
- Tests: live source read-back length 53,691; one executable inline JavaScript block compiled; catalog generator returned 10,000 entries, 10,000 unique names, and exactly 2,500 per category; banana prices returned $0.22 and $3; legacy IDs remained 0–9,999 and new IDs 10,000–19,999; cloud load/save/force-save/reset hooks remained present. Read-only query found three existing Clicker save rows.
- Not tested: browser rendering, trade interactions, stock/demand changes, mobile layout, or browser cloud save/reload. No player save rows or schema were modified. No GitHub application code was changed and no website deployment was initiated.
- Next: browser-test category counts, search/filter, all six bulk sizes, stock/cash/inventory caps, selling legacy inventory, and cloud save/reload without resetting player data.


## 2026-11-28 — Clicker Marketplace removed; Mechanic special job added

- Contributor: Hunter (ChatGPT-assisted). Target: live shared Supabase project `pqlywqqkdawrpxabnfmt`, game `clicker_mx111eko`.
- Removed Marketplace navigation/page, the catalog generator, market trade and filter functions, inventory/net-worth valuation, and market fields from the save snapshot.
- Added a separate Mechanic Garage page, not an entry in the existing career array. This avoids changing career indexes and corrupting existing unlock/equip saves.
- Added three illustrated vehicle choices (2025 Toyota Camry, 2025 Ford F-150, 2025 Tesla Model 3). The repair job has four clickable stages: inspect engine, replace oil/filter, inspect brakes, and final wheel/safety check.
- Final-stage payout is 30% of cash balance at completion. No repair cost is deducted. Payout increments cash, earned, worked, and mechanicJobsCompleted.
- Active repair vehicle/stage and completed mechanic job count are included in the existing version-1 cloud snapshot. Old version-1 snapshots without mechanic fields remain supported; legacy marketplace data is ignored and dropped on the next save.
- Verification: live source readback length 37,659 characters; one executable inline JavaScript block compiled; no Marketplace UI/catalog/trading references remain; cloud load/save/force-save/reset hooks remain; isolated payout simulation confirmed $1,000 cash → $300 reward → $1,300 cash, with counters incremented and repair order cleared. Snapshot check confirmed mechanic count/progress fields and no market state.
- Not tested: real iframe/browser rendering, car selection and repair buttons, mobile layout, or actual cloud save/reload. No player save rows or schema were modified; only `public.games.code` for the Clicker row was updated. No GitHub application code was changed and no website deployment was initiated.
- Next: reload Clicker → Mechanic and test all three cars, all four repair steps, 30% payouts at multiple balances, resume after reload, and cloud save/reload without resetting player progress.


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


## 2026-11-28 — Clicker balance values no longer overflow by design

- Contributor: Hunter (ChatGPT-assisted). Target: shared Supabase game `clicker_mx111eko`.
- The earlier font-size-only change did not solve long-value overflow. Replaced it with compact balance formatting for the three top cards: Cash Balance, Net Worth, and Passive Income. Large values now use K/M/B/T and extended suffixes up through Vg; the number scale calculation avoids floating-point boundary errors at decillion-scale values.
- Updated desktop/mobile value styles to constrain text within the card and removed the mobile `overflow:visible` rule. Preserved the three-card horizontal top row.
- Kept game calculations, cloud save/load/reset behavior, save snapshot, player data, schema, and other games unchanged.
- Tests: live row read-back confirmed all three renderers use compact formatting, extended suffix logic is present, no `overflow:visible` remains, overflow clipping guard exists, and three-column layout remains. Standalone formatter checks passed for $0, $1.23K, $1.25M, $3.4T, $1Dc, $1Nod, and a negative balance.
- Not tested: real browser or iPhone visual rendering. No player save rows were modified.
- Next: reload Clicker and visually confirm all three top values fit inside their cards on the user's phone.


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


## 2026-11-29 — Removed Stocks and Cryptocurrency from Live Clicker

- Updated live `public.games` row `clicker_mx111eko` in Supabase; code length is now 49,179 characters.
- Removed Stocks and Cryptocurrency navigation, pages, catalogs, trading handlers, simulated price movement, and portfolio-value calculations.
- Preserved Investments, Real Estate, 300-property ownership/upgrades/rental income, businesses, careers, mechanic progress, and the cloud save/load system.
- Added one-time backward-compatible liquidation of any legacy stock/crypto holdings into cash using their last saved simulated prices. New snapshots omit the removed market fields and mark the conversion complete to prevent repeat crediting.
- Validation: embedded JavaScript syntax passed; static removal/preservation checks passed; legacy liquidation arithmetic test passed ($5,000 cash + 2 AAPL shares at $250.42 + 0.5 BTC at $93,429 = $52,215.34). No player save rows were directly edited. No live browser test was available.


## 2026-11-29 — URL Runner YouTube embed fix (development only)
- Contributor: Hunter (ChatGPT-assisted). Target: `development` branch; no merge or deployment.
- Updated `index.html` URL Runner so standard YouTube watch links, youtu.be short links, Shorts, live links, embed links, and playlist URLs are converted to YouTube's official privacy-enhanced `youtube-nocookie.com` embed player. Other website URLs continue loading unchanged.
- Added the iframe permissions needed for normal YouTube playback (encrypted media, picture-in-picture, fullscreen, and related features) and clarified that owner-disabled embeds, age/account/region restrictions, and other sites' frame policies may still require opening a new tab. No proxy or restriction bypass was added.
- Verification: read the updated file back from GitHub; JavaScript syntax checks passed for both inline scripts; five URL-conversion cases passed (watch, youtu.be, Shorts, live, playlist); non-YouTube URLs correctly remain unconverted.
- Not verified: actual playback in a real browser, videos that disallow embedding, school/network filtering, and mobile layout. No main-branch application code, Supabase data, player data, or deployment was changed.
- Next: preview on the development branch and test a public embeddable YouTube video plus a video that disallows embedding. Only merge/deploy after explicit approval.


## 2026-11-29 — Restore game descriptions in both editors

- Contributor: Hunter (ChatGPT-assisted). Target: main website frontend and shared Supabase database.
- Restored a 2,000-character Game Description field in the shared editor used by Admin Edit and per-game Edit Code. Existing descriptions are prefilled, and the Games Library card refreshes after the description RPC confirms success.
- Added and applied separate permission-checked RPCs: admin editing validates the designated site administrator; per-game editing validates the signed-in player and that game's edit code. Public wrappers use SECURITY INVOKER; private helpers enforce authorization. No game IDs, source code beyond the editor workflow, or player save rows were reset.
- Frontend commit: `32f94975932ab62a3f6db2f917be5d58b8e5aabf`. Applied Supabase migrations `restore_game_description_editors` and `secure_game_description_rpc_grants`. Consolidated SQL file commit: `9bcba57eec094d6f3e0bd1028b162ed249f5ae54`.
- Testing: main source read-back; 2 executable inline scripts passed V8 syntax compilation; no duplicate HTML IDs; both RPC calls present. Database read-back confirmed final function security modes and grants. Security advisor showed no new description RPC warning after hardening.
- Blockers: real browser interactions and confirmation that GitHub Pages has finished publishing were not available. No player data was changed.
- Next step: user reloads the live site and checks both editor paths, then confirms the saved description appears on the Games Library card after a refresh.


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


## 2026-11-29 — Revert recent Profile additions and restore guest play

- Contributor: Hunter (ChatGPT-assisted). Target: main.
- Removed Account ID setup/sign-in/sign-out and shared-account username/password/connection UI from Settings → Profile. Kept the existing nickname field, cooldown, and nickname save flow.
- Removed profile-only account handlers from the frontend while preserving the admin-side player-account deletion integration.
- Removed the anonymous-session rejection in `playGame`; game source is now loaded with the existing automatic visitor session, so players do not need to sign in interactively to play.
- Kept existing games, descriptions, admin tools, profile nicknames, save logic, account mappings, Supabase schema, Edge Functions, and player data untouched. No player save rows were deleted or reset.
- Tests: both executable inline scripts compile; no duplicate HTML IDs; profile account controls absent; nickname editor retained; mocked anonymous visitor session successfully reached the game launch flow.
- Blocker: no full live browser test; the live Pages URLs were not accessible from this test environment, so publish status is unconfirmed.
- Next: verify the Pages deployment and test guest game launch on the published site.
- Commit: 5e69a972ce7ca80a4cc57bfef76f13f5ba48c206.


## 2026-11-29 — Repair player registration and restore 15-digit Account IDs

- Contributor: Hunter (ChatGPT-assisted). Target: main and shared Supabase project `pqlywqqkdawrpxabnfmt`.
- Diagnosed the broad player-action failure: the Auth signup trigger attempted to insert `player_profiles` with only `user_id`, but `public_id` is NOT NULL and had neither a default nor a profile trigger. Fresh visitor registration consequently failed.
- Applied migration `restore_15_digit_player_account_ids`: added a private monotonic 15-digit sequence and a SECURITY DEFINER BEFORE INSERT trigger that assigns the ID server-side.
- Added matching SQL source at `database/restore_15_digit_player_account_ids.sql`.
- Tests: a transaction-scoped synthetic Auth signup automatically created profile ID `100000000000000`; the value passed the 15-digit constraint and the transaction was rolled back. The application inline script passed V8 syntax compilation. All 77 inline onclick handlers were matched to application functions; no duplicate HTML IDs.
- Blockers: no full live-browser interaction test or Pages deployment confirmation. All admin rows were deleted earlier at the user's explicit request, so Admin Panel-only actions are not expected to work until admin access is re-established.
- Next: browser-test a new visitor's ID display/copy, profile nickname save, game launch and autosave; do not recreate admin access without a separate instruction.
- Migration commit: `a2afe30b1f282b3dd9064d30ec1c148ff4041f8c`.


## 2026-11-29 — Repair stale visitor session blocking game launch

- Contributor: Hunter (ChatGPT-assisted). Target: main.
- Root cause: `acquireVisitor()` trusted a cached, unexpired browser session without checking that its access token still mapped to the same existing Supabase Auth user. After account deletion or session invalidation, `registerPlayer()` attempted to insert `player_profiles.user_id` for a UUID no longer present in `auth.users`, triggering the `player_profiles_user_id_fkey` error and blocking Play Now.
- Fix: before reusing a cached unexpired visitor session, call Supabase Auth `/user` with its token and confirm the returned user ID matches the cached ID. Invalid/expired tokens now continue through the existing refresh flow; an invalid anonymous session can be replaced by a fresh anonymous signup, while a saved non-anonymous account is not silently replaced.
- No database schema, Auth users, profiles, game saves, game source, or player data were modified. No account or save data was deleted.
- Commit: `e61efb4c53a02073e425013af14717f7e470a4d4`.
- Verification: source read-back confirms the session validation is present and the old unconditional cached-session return is gone. A real live-browser Play Now test remains outstanding; ask the user to reload the website and try a game.


## 2026-11-29 — Recover stale anonymous sessions during player registration

- Contributor: Hunter (ChatGPT-assisted). Target: main.
- Supabase Auth can continue accepting an access token after its Auth user has been deleted, so the earlier `/auth/v1/user` check alone did not prove that the Auth user still existed. Production Postgres logs confirmed repeated `player_profiles_user_id_fkey` failures for deleted user IDs.
- Updated the shared request helper to preserve Supabase error codes. During visitor registration, a foreign-key failure for an anonymous session now clears only that browser's stale visitor-session cache, creates a fresh anonymous Auth session, and retries profile registration. Saved non-anonymous sessions are not silently replaced.
- No database schema, Auth account, profile, game save, or game source was changed. No player data was deleted or reset.
- Commit: `0c73af75d9c867e5329f754cf42f55cfeae8f027`.
- Static checks confirmed the error code is captured, the FK-specific recovery branch is present, the old cache is cleared before signup, and the non-anonymous guard remains. A real Play Now browser click and GitHub Pages publish confirmation are still outstanding.


## 2026-11-29 — Recover stale deleted player sessions (Hunter / ChatGPT-assisted)
- Fixed the player identity recovery path used by the Games tab. If a phone/browser retains a Supabase Auth session whose user was deleted during the authorized account reset, profile registration now detects the foreign-key error, discards only that stale player-session key, creates a fresh anonymous player identity, and retries registration.
- The recovery is limited to the visitor session and does not clear unrelated browser storage or game-local restore data. Admin identity handling is unchanged.
- Validation: verified the exact stale-session condition and retry path in `index.html`; a live mobile-browser click test is still required.


## 2026-12-03 — Published mandatory Admin Panel reauthentication

- Contributor: Hunter (ChatGPT-assisted). Target: main. Commit: `0e1e96a5258374fceca805058e2f742951fb15d0`.
- Changes: main now uses the single Admin Panel access code `01000010` instead of email/password. Every Admin Panel entry requires code entry again, including the primary administrator. Opening the prompt revokes an existing in-memory admin unlock and clears any saved admin session. Automatic identity-based unlock and refresh restoration are removed. The code is only the first gate; the existing server-side administrator allowlist RPC remains mandatory.
- Shared Supabase: no schema, permission, or player-data changes.
- Tests: both executable inline JavaScript blocks passed syntax compilation. Static checks passed for code presence, email field removal, removal of automatic unlock/restore, mandatory code-gated navigation, modal revocation, and retained server-side allowlist verification.
- Blockers / unverified: no interactive browser test performed.
- Next step: test incorrect/correct code and allowlisted/non-allowlisted identities in a browser, including repeated Admin Panel entry.

## 2026-12-04 — Shared access startup message
- Replaced the misleading “Checking shared access” lock-overlay text with a clear unavailable-status message when the shared lock state cannot be verified.
- Kept the fail-closed shared-lock behavior and administrator-enforced tab locks intact; no access checks were removed.


## 2026-12-04 — Removed shared tab-lock feature

- Contributor: Hunter (ChatGPT-assisted). Target: main. Commit: `72ae2d64b9890f81ca6d585e044ee31fc5b5be82`.
- Changes: removed the shared tab-lock startup reads, enforcement checks, lock overlays/badges, and Admin Panel Manage Locks controls. URL Runner, Games, and Information no longer depend on `public.tab_locks` responding before visitors can use the site.
- Preserved: player accounts, game saves, shared game library, announcements, Information content, and Admin Panel authentication/permissions.
- Shared Supabase: no table, schema, RLS, or player-data changes; the existing `tab_locks` table is left untouched and unused by this frontend.
- Tests: static scan confirms no remaining frontend references to tab-lock functions, UI, or `tab_locks`. A live browser/proxy test remains unverified.
