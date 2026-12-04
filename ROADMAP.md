# Development roadmap
Owner: Hunter. Updated 2026-11-27. All unchecked items are pending; do not infer completion from a commit. Work sequentially, one phase at a time. Branch from the latest approved integration base, not stale main. Keep dependencies together; no merge or deploy without permission. Read PROJECT_CONTEXT.md, AGENTS.md and DEVELOPMENT_LOG.md first. Proposed tables are design options, not instructions to blindly create duplicates.

## Phase 0 — Cloud saving release gate (in progress)
- [x] Existing GTA save requests and persisted row verified on main.
- [x] Force Save button, reusable template, generation-aware host and reset polling implemented (new host/template on gameplay-persistence-standard).
- [ ] Test local preview: unique player identities, changed state every 5 seconds, unchanged state no writes, force save, cross-tab restore, two-user isolation, draft persistence, open-session admin reset and stale generation rejection.
- [ ] Review direct-write permissions and reset races; require generation-aware save path, including legacy clients. Never erase actual player data in testing.
- [ ] Obtain approval before merge/release.

### Phase 0 review update — 2026-11-27

- Read-only review completed on `gameplay-persistence-standard` (head `cadba4df48afcc7a40c1ca7bf1bdec640d28e20b`); existing sandbox and host message-source checks were inspected.
- Security review found authenticated direct INSERT/UPDATE privileges plus own-row policies on `player_game_data`. This bypasses the generation-aware RPC and advisory locks. Treat as a release blocker; no live permission/function changes were made.
- Local browser tests remain unrun because this environment could not access GitHub for a local clone and has no interactive browser preview. No real player data was written or deleted.
- Next: obtain approval for the live permission/function redesign, then run the full disposable-player browser test matrix. Keep all Phase 0 checkboxes open until verified.

## Phase 1 — User settings and IDs (request 4)
- [ ] Settings button available to every player.
- [x] Display and copy a stable, unique 15-digit public account ID in the Games header; keep the underlying Supabase auth UUID private to account operations.
- [ ] Test same-browser tabs, different identities, admin/non-admin, mobile. Explain anonymous identity limits (different browser or cleared storage).

## Phase 2 — Progress and data management (request 5)
- [ ] Dedicated admin erase/data tab.
- [ ] Select all players/all games, all players/one game, one user, or multiple selected users.
- [ ] Show explicit scope and destructive confirmation, with affected count when practical.
- [ ] Extend existing reset RPCs and generation model to support scoped resets without invalidating unrelated saves unnecessarily. Consider per-game generations, transactional locking and least privilege.
- [ ] Test every scope with disposable fixtures, authorization, unrelated saves remaining intact, and stale open clients unable to resurrect deleted data. Roll back test writes.

## Phase 3 — Adjustable game box sizes (request 8)
- [ ] Admin can choose small or large per game; persist choice in existing game metadata or a suitable column.
- [ ] Responsive layout uses space efficiently and minimizes scrolling. Popular games may be manually assigned larger boxes; preserve existing designs.
- [ ] Test mobile/desktop layout, reload persistence, publication visibility and non-admin write denial.

## Phase 4 — Publishing guidelines (request 6)
- [ ] Public Guidelines tab covering allowed games, submission requirements, safety, privacy, intellectual property, prohibited content, moderation/rejection reasons and mandatory save compatibility.
- [ ] Obtain owner's approval for policy details; do not invent school policy.
- [ ] Test accessibility on phone and desktop.

## Phase 5 — Creator tab and testing (request 2, part A)
- [x] Creator tab available to all users; create named games with editable code, save and update own creations.
- [x] Support HTML/CSS/JS in one HTML file; provide an isolated sandboxed preview to run/test before submission.
- [x] Add a Code button beside every game; it prompts for an access code only when enabled.
- [x] Request to Publish submits the saved draft snapshot to the Phase 6 moderation queue; creators can cancel pending requests.
- [x] Store private drafts in Supabase under creator ownership. The draft UUID remains stable when edited; public games and gameplay progress are not modified by draft edits.
- [x] RLS: creator-only read/write/delete, with designated admin read access. Preview iframe has scripts only, no same-origin permission, and receives no site credentials.
- [ ] Browser-test draft persistence, editing, non-admin access, mobile preview and cloud-save integration. SQL RLS isolation test passed inside a rolled-back transaction using existing accounts; JavaScript syntax check passed.

## Phase 6 — Publishing requests and moderation (request 2, part B)
- [x] Submissions appear in the admin Creator Requests panel with creator public ID, game, version, date and sandboxed review preview.
- [x] Admin can accept/publish or decline; decline requires an explanatory note visible to the creator.
- [x] Approval publishes the exact submitted snapshot; draft edits after submission do not alter the review snapshot.
- [x] Track pending/approved/rejected/cancelled status, reviewer, timestamps; unique pending-per-draft constraint prevents duplicate requests.
- [ ] Browser-test creator submit, admin review UI, public visibility, decline/resubmission and unauthorized UI actions. SQL transaction test passed for owner isolation, snapshot approval, access verification and publisher exemption; JS syntax check passed.

## Phase 7 — Game passwords and access management (request 3)
- [x] Admin Game Manager provides per-game enable, replace and disable controls for access codes (stored as bcrypt hashes); no separate Passwords tab or user code-request queue yet.
- [ ] Add optional user code-request/approval flow if required; current users enter a code supplied to them outside the app.
- [x] Creator edits remain private drafts; public versions change only after a new revision is reviewed and approved.
- [x] Server-side RPC enforces access; only bcrypt hashes are stored, raw codes are never returned, failed attempts are limited to five per 15 minutes, and admin can disable/rotate. Publisher and admin bypass is enforced server-side.
- [ ] Browser-test code prompts, reload, rotation, disabled state, invalid attempts, unauthorized admin actions and owner edit workflow. SQL transaction test passed for wrong/correct code, disabled code and publisher exemption.

## Phase 8 — Scheduled publishing/unpublishing (request 1)
- [ ] Admin Publish tab schedules specific dates/times for a game or other supported content to go public or private.
- [ ] Explicit timezone, edit/cancel scheduled actions, show upcoming and completed jobs.
- [ ] Use reliable server-side scheduler (evaluate Supabase Cron and available limits); UTC storage, idempotency, transactional update and retry/error visibility. Never rely on admin browser remaining open.
- [ ] Test schedule execution with browser closed, timezone conversion, cancel, simultaneous events, permissions and private/public visibility.

## Phase 9 — Real-time announcements (request 11)
- [ ] Admin Announcements feature with title, message and Send button.
- [ ] Persist announcements, deliver to all connected users without refresh using authorized Supabase Realtime; load relevant announcements for reconnecting users.
- [ ] Render messages as text, not executable HTML. Admin-only writes, public/authorized reads, deduplication.
- [ ] Test multiple tabs/users, reconnect, unauthorized write, mobile UI and realtime latency.

## Phase 10 — Additional languages (request 7)
- [ ] HTML/CSS/JavaScript support and browser sandbox testing.
- [ ] Evaluate Java and other common languages (e.g. Python) with browser-compatible runtimes or isolated execution infrastructure; document supported language/version limits.
- [ ] Provide appropriate testing environment per supported language; no arbitrary execution on production server, no access to credentials, restricted network, CPU/memory/time quotas.
- [ ] Ensure each runtime supports the save bridge. Test sample game per language and malicious/resource-intensive input safely. Do not promise native Java in an iframe without a runtime.

## Phase 11 — URL Loader and compatibility (requests 9 and 10)
- [ ] Separate URL Loader-only admin panel to keep main admin and Games tab uncluttered.
- [ ] Admin browsing on/off switch and blocked website/URL list, persisted and enforced for supported navigation.
- [ ] Detailed search bar, address bar, back/forward/navigation and supported website browsing.
- [x] YouTube: use supported official embeds for embeddable videos, with clear unsupported-content fallback (implemented on development; real-browser playback test pending).
- [ ] Diagnose tungtung.beauty initialization and compatibility (console/network, origin, CSP, embedding permissions, URL validation); use supported integration or external navigation where permitted if embedding cannot work.
- [ ] Respect iframe policies, site terms and school/network restrictions; no proxy or bypass of access controls. Do not claim full browser compatibility. Block unsafe URL schemes and keep credentials outside frames.
- [ ] Test supported and blocked URLs, navigation, toggles, access controls, errors and responsive layout.

## Definition of done for every phase
- [ ] Inspect current files/schema, plan changes and dependencies; use separate branch and avoid unrelated edits.
- [ ] RLS/authorization checks and migration review if needed; no secrets, no production data destruction.
- [ ] Run syntax, functional, regression and relevant security tests; document actual results and blockers.
- [ ] Update roadmap checkboxes, PROJECT_CONTEXT.md and DEVELOPMENT_LOG.md.
- [ ] Stop for review before merge or deployment. No live Supabase changes without explicit approval.


### Phase 0 security fix update — 2026-11-27

- [x] User approved the narrowly scoped live Supabase security change.
- [x] Applied migration `route_player_game_saves_through_generation_guard`: authenticated players no longer have direct INSERT/UPDATE privileges on `player_game_data`; the public SECURITY INVOKER save RPC delegates to a private SECURITY DEFINER helper that validates identity and expected generation, and retains the advisory-lock protocol.
- [x] Verified grants and function access after migration: authenticated SELECT and save RPC access remain; direct INSERT/UPDATE are denied; anon cannot use the private schema or execute its helper.
- [x] Add the matching migration SQL file to the existing `gameplay-persistence-standard` development branch so repository migration history matches the live database.
- [ ] Re-test a successful save, stale-generation rejection, and reset race with disposable authenticated identities only. No synthetic auth user or player data was created/changed during this session.
- [ ] Run the Phase 0 browser preview matrix. A successful post-migration save and all browser flows remain unverified.
- Existing unrelated Supabase advisor findings were left untouched. No app-code merge or website deployment occurred.


### Phase 0 migration file synchronization — 2026-11-27

- [x] Added and read back the matching live migration on `gameplay-persistence-standard` (`supabase/migrations/20261128013628_route_player_game_saves_through_generation_guard.sql`; commit `fb563dbd5d2accac248cfe65d796ff67c310c127`).
- [ ] Re-test the successful save path, stale-generation rejection and reset race with a disposable authenticated identity. No test identity was created and no player data was touched.
- [ ] Complete the local/browser preview matrix. Phase 0 remains open; no merge or deployment.


### Phase 1 account ID progress — 2026-11-27

- [x] Applied live migration `20261128024629_add_unique_15_digit_player_ids` to project `pqlywqqkdawrpxabnfmt`.
- [x] Added a database-generated 15-digit public ID to `player_profiles`, with a unique constraint and a 15-digit range check. Existing Supabase UUIDs, profile ownership, player save rows and game rows were not rewritten.
- [x] Added a private, non-client-executable Auth signup trigger that creates a player profile for future Auth accounts.
- [x] Updated the Games header to display the public account ID and provide a Copy ID button. Admin User Data list and selected-user reset now use the 15-digit public ID; the UI resolves it to the internal UUID before invoking the existing reset RPC.
- [x] Database verification: 4 existing profiles, 4 distinct public IDs, all 15 digits; signup trigger exists; trigger function is not executable by anon or authenticated clients.
- [x] JavaScript syntax check passed for the application script after the account ID changes.
- [ ] Browser verification for existing and newly created users, clipboard, mobile layout and admin reset selection remains pending. No test Auth users were created and no player data was modified.
- [ ] Settings tab and cross-browser identity behavior remain pending.
- Next: continue Phase 1 verification/settings, then return to the creator/publishing phases. Phase 0 browser release-gate checks also remain open.


### Phase 5 implementation update — 2026-11-27

- [x] Applied live Supabase migration `20261128025139_create_creator_game_drafts`; matching SQL committed under `supabase/migrations/20261128025139_create_creator_game_drafts.sql`.
- [x] Added authenticated-only Data API grants and RLS. Each creator can read, insert, edit and delete only their own drafts; the designated administrator can read drafts. Anonymous Supabase Auth sessions use the authenticated Postgres role in this project.
- [x] Added the Game Creator navigation tab and editor for title, description, HTML source, HTML upload, save, edit, delete and isolated preview. Publishing request now submits a saved draft snapshot to the Phase 6 moderation queue.
- [x] SQL RLS test passed in a rolled-back transaction using two existing player identities and the admin identity: another player could not read or update the draft; owner and admin could read it. No test account or persistent test draft was created.
- [x] Application JavaScript syntax check passed. Code is limited to one HTML file with embedded CSS/JavaScript (200 KB); other language runtimes are not enabled.
- [ ] Interactive browser, mobile and real draft persistence tests remain pending. Phase 0 autosave release-gate testing also remains open.
- Next: browser/mobile verification for Phases 5–7; then continue the remaining roadmap phases.


### Creator publishing and game access update — 2026-11-27

- [x] Applied live migration `20261128025336_add_creator_game_publishing_review` and committed matching SQL. Added immutable submission snapshots, revision tracking, pending-request uniqueness, owner/admin read policies, creator cancellation, admin-only moderation RPC and publication to `games`.
- [x] Applied live migration `20261128025551_add_secure_game_passcodes`, then `20261128025612_secure_game_access_codes_and_sources` and `20261128025940_remove_legacy_public_game_access`. Passcodes live only in private schema; game source is returned only by a server RPC after publication and access checks; public/authenticated clients have no SELECT grant on `games.code`.
- [x] Added Creator submit/cancel/status UI and Admin Creator Requests panel with sandboxed preview, creator 15-digit public ID, accept/publish and decline with required note.
- [x] Added Code button beside every game and per-game Access Code controls in Admin Game Manager.
- [x] Rolled-back SQL integration test passed after moving privileged functions into the private schema: creator submits; admin approves; code-required state is reported; correct code returns source; publisher bypass succeeds; non-admin cannot change access. Verified no SELECT grant on `games.code` for anon/authenticated.
- [x] Application JavaScript syntax check passed (four executable inline scripts; JSON script blocks excluded).
- [ ] Browser/mobile UI tests and real Data API round-trips remain pending. Phase 0 save release gate remains open. Current frontend calls authenticated public RPC wrappers for private-schema functions; it does not call the retired public access-code functions.
- [ ] A user-facing code-request/approval queue is not implemented; code distribution is currently handled outside the app.
- Note: only HTML/CSS/JS in one HTML file is supported; other language runtimes are not enabled.


### Final database/index validation — 2026-11-27

- [x] Applied migration `20261128030158_index_creator_and_game_access_foreign_keys` and committed its SQL. Consolidated creator-draft SELECT into one owner/admin policy and added indexes for creator/reviewer/game-owner/access-settings/access-attempt foreign keys.
- [x] Performance advisor no longer reports unindexed foreign keys for the new creator/publishing/passcode tables. Remaining warnings are on pre-existing tables/policies; unused-index INFO entries are expected while new tables are empty.
- [x] Final DB counts: 0 drafts, 0 submissions, 0 passcode settings, 0 access-attempt rows; existing games=1 and player saves=1 unchanged.
- [x] Confirmed anon/authenticated cannot SELECT `public.games.code`; authenticated can read game metadata and execute only the gated source RPC. Public RPC wrappers are SECURITY INVOKER; privileged implementations live in private schema.

### Final Creator/Publishing/Passcode verification — 2026-11-27

- [x] Re-audited the player launch path and fixed cached-source precedence: after the gated source RPC succeeds, the returned source is now authoritative even when legacy local game metadata exists (commit a0ef7bac9bab578a5dbb44b0d67ccc0a725aa021).
- [x] Re-ran application validation: executable inline JavaScript and embedded JSON blocks parse; required Creator, moderation, player and account-ID elements are present.
- [x] Rollback-only database integration test passed for creator submit/edit/cancel/resubmit, admin queue/approval, passcode challenge/wrong/correct, publisher exemption and disabled access. No test records persisted.
- [x] Verified 4 unique 15-digit player IDs and source confidentiality grants. Existing counts unchanged: 1 game and 1 player save.
- [ ] Browser/mobile UI and real Data API round-trip tests remain pending; no interactive browser was available.

### Separate private creator testing area — 2026-11-27

- [x] Added a dedicated Game Testing navigation tab/page with its own sandbox iframe.
- [x] Added a private picker for the signed-in creator's saved drafts and Test actions in the draft list.
- [x] Routed unsaved creator previews to Game Testing without adding drafts to the public Games Library.
- [x] Confirmed the existing Games Library renderer does not reference creator draft records; inline JS/JSON syntax checks pass.
- [ ] Browser/mobile visual regression test remains pending.


### Creator save-compatibility review affordance — 2026-11-27

- [x] Added Creator button to copy the full current HTML source for a manual ChatGPT save-compatibility review, with clipboard fallback and visible errors.
- [x] Kept the existing publish submission snapshot and admin review queue unchanged; no checkbox or schema change.
- [ ] Test clipboard behavior in supported browsers and mobile.
- [ ] Paste an actual creator game into review and verify its save adapter before declaring compatibility. Phase 0 browser persistence checks remain open.


### Remove Game Creator feature — 2026-11-27

- [x] Removed Game Creator and Game Testing navigation/pages.
- [x] Removed admin Creator Requests UI and creator draft/submission frontend workflows.
- [x] Preserved Games Library, Game Manager, player saves, account IDs and game access controls.
- [x] Left Supabase creator tables/migrations and any records untouched; backend cleanup is intentionally not included.
- [x] JavaScript and embedded JSON syntax validation passed after removal.
- [ ] Browser/mobile visual regression and deployed-site verification remain pending.


## Per-game Edit Codes — 2026-11-27

- [x] Games Library **Edit Code** opens the source editor rather than launching the game.
- [x] Admin Game Access now provides **Set Edit Code** on each published game; the admin can set, replace, or disable each code independently.
- [x] Each game has a distinct code; the backend rejects assigning the same code value to another game. A code grants source editing for that game only.
- [x] Applied migrations `20261128040502_add_per_game_owner_edit_codes` and `20261128040605_remove_shared_global_owner_code`. Codes are bcrypt-hashed in private tables; attempts are rate-limited per player and game. The global shared Owner Code system and its stored hash were removed.
- [x] Rollback-only SQL tests confirmed distinct-code assignment, duplicate-code rejection, cross-game unlock rejection, cross-game source-update rejection, and successful update with the matching code.
- [ ] Browser/mobile UI and real player-session Data API tests remain pending. Verify admin per-game code setup and code-holder edit/save flow; confirm Play Now, Access Code, and Game Save Code remain independent.
- [ ] Confirm production deployment status; main-branch commits may trigger the configured deployment workflow.


## Game Save menu restore-cache bug — 2026-11-27

- [x] Initialize the missing `localRestores` Map used by game open, save-code restore, source edit and reset flows.
- [x] Validate both executable inline JavaScript blocks after the fix.
- [ ] Verify in a browser: open Game Save Code, close with Done/X, restore from a code, re-open the game, and confirm no restore-cache ReferenceError. Check mobile layout too.


### Local restore cache follow-up — 2026-11-27

- [x] Replaced the editor/game restore cache's lexical binding with the explicit shared `window.localRestores` property after the user reproduced `Can't find variable: localRestores` in the Edit Code save screen. Read-back verified one initializer, seven references, and successful syntax compilation of all inline scripts. Commit: `9c7169fc4324a9caec51ae3cb684f3ce187243c9`.
- [ ] Verify the actual served Safari/mobile Edit Code save flow after the site refreshes. Deployment/served revision remains unverified.


## 2026-11-27 — Game last-updated display

- [x] Add a source-update timestamp to each game and show `Last updated` above its Play Now button in the Games Library. Database trigger updates the timestamp only when source code changes; frontend displays the localized timestamp.
- [x] Apply migrations `20261128041456_add_game_source_last_updated_timestamp` and `20261128041533_use_wall_clock_for_game_source_updates`; commit matching SQL files on `main`.
- [x] Verify trigger advancement with a synthetic game row that was deleted after the test, confirm frontend field mapping/selects, and syntax-check all inline scripts.
- [ ] Verify the display and timestamp refresh in a real mobile/desktop browser after deployment. Existing games' displayed starting time is the timestamp feature's introduction baseline, not a historical edit date.


## 2026-11-27 — Shared game library connection

- [x] Fix missing `SELECT` table grants on `public.games` for `anon` and `authenticated`; published-game visibility remains constrained by existing RLS. Applied migration `20261128041830_grant_public_read_access_to_games` and committed SQL file `269d85d7d6513791a9fa09d05bb8400bf7f9cfb5`.
- [x] Add a visible library-load error and Try Again action rather than an indefinite connecting message; frontend commit `f0e0ccd5c8344ee559b5066b2803d27f132013f1`.
- [x] Verify both roles have SELECT privilege and all inline scripts compile.
- [ ] Confirm actual mobile/desktop browser load and deployed site revision.


## 2026-11-27 — Per-game announcements

- [x] Add optional 500-character announcement per game, editable in the per-game Edit Code screen and displayed above that game's picture in Games Library.
- [x] Save source and announcement together through an authenticated RPC guarded by that game's existing editing code; preserve game ID and player save data.
- [x] Refresh the current listing immediately after save; other open library pages use the existing 15-second refresh interval.
- [x] Apply migration `20261128042234_add_per_game_announcements` and commit matching SQL file; verify with rolled-back synthetic row test, function privilege checks, and JavaScript syntax validation.
- [ ] Visually verify edit/save/listing behavior on mobile and desktop browsers.


## 2026-11-28 — Settings and player nicknames

- [x] Add Settings menu to the left of the top navigation, with a Profile screen.
- [x] Allow a player to set/change their nickname once every 24 hours, enforced by the database timestamp.
- [x] Add admin-only Settings → Other Profiles to search profiles and edit other players' nicknames.
- [x] Enforce global case-insensitive uniqueness with a database unique index; collisions return a clear message.
- [x] Apply migration `20261128130238_add_unique_player_nicknames`; verify RPC permissions, cooldown, unique index behavior, and JavaScript syntax. Rollback-only tests left real profile data unchanged.
- [ ] Verify the settings menu and nickname editing flows visually on mobile and desktop browsers.


## New game — Gunfire Slayers (2026-11-28)
- [x] Add published game row with stable ID `game_gunfire_slayers`.
- [x] Add original arcade arena gameplay with bot opponents, timed match, rounds, elimination streaks, shield and match results.
- [x] Add desktop keyboard/mouse and mobile touch controls.
- [x] Add settings board with horizontal/vertical sensitivity; moderate 1.0x defaults; smart aim assist OFF by default.
- [x] Persist career stats and settings using the existing generation-aware cloud-save bridge.
- [ ] Browser-test match flow, bot behavior, mobile touch, sensitivity settings, aim assist, reload restore, force save and two-player save isolation. No browser tests have been run yet.
- [ ] Confirm the deployed library card and game launch on desktop and mobile.

- [x] Rebalance opening match after mobile screenshot: two initial bots, slower movement, slower/less frequent enemy fire, reduced incoming damage and mobile hold-to-fire.
- [ ] Verify that the opening match remains fair and that mobile aim/fire controls work correctly on a real device.

- [x] Fix Gunfire Slayers overlay stacking so hidden screens no longer intercept taps.
- [ ] Verify mobile Play Again, Main Menu, Settings and Career Stats buttons in-browser.


## Gunfire Slayers first-person rebuild (2026-11-28)
- [x] Replace top-down view with first-person ray-cast 3D-style arena and perspective rendering.
- [x] Add first-person sci-fi energy device visual, crosshair, bot depth sorting and hit feedback.
- [x] Add desktop pointer-lock look and WASD movement; mobile movement/look sticks and hold-to-fire.
- [x] Preserve stable game ID, existing save bridge, career stats, sensitivity settings and aim-assist preference.
- [ ] Browser-test desktop pointer lock, mobile touch controls, match transitions, settings, stats and cloud-save roundtrip.
- [ ] Review rendering quality and performance on real phone and desktop; verify deployed library launch.


## Gunfire Slayers input availability hotfix (2026-11-28)
- [x] Do not disable Play when cloud-save load fails; allow local-only matches without writing uninitialized snapshots.
- [x] Prevent late cloud-load retries from overwriting stats after local play begins.
- [ ] Diagnose why the cloud-save load handshake is failing, if still reproducible.
- [ ] Browser/iPhone test every menu, match, touch control and save flow.


## New request — durable player accounts (2026-11-28)

- [ ] Replace the nickname-only player experience with account creation and Sign In / Sign Out.
- [ ] Username: 3–15 characters, case-insensitive uniqueness. Passcode: 5–15 digits (warn that longer passcodes are safer).
- [ ] Upgrade an existing anonymous Auth user in place so its UUID and all saved game data are preserved.
- [ ] Deploy the server-side account-claim function before enabling the frontend flow. Source is committed in `supabase/functions/claim-player-account/index.ts`, but deployment was blocked and the function is not active.
- [ ] Test existing-account claim, username collision, invalid passcodes, sign-out, sign-in on another device/browser, and unchanged player save rows. Do not use or reset real player save data for testing.


## Phase 1 — Player account continuity (shared account option)
- [x] Add server-side shared account records with private bcrypt password hashes and per-username failed-attempt throttling.
- [x] Add Profile controls to create a shared account, join an existing account with its password, and leave a shared account.
- [x] Route cloud game progress loading, generation checks and saving through the shared account owner so joined devices share progress.
- [x] Preserve original anonymous identities and saves when a member leaves; do not delete or migrate player save rows.
- [x] Make admin reset resolve a selected member to the shared save owner.
- [ ] Browser-test account creation, correct/incorrect join passwords, two-device shared progress, leaving, nickname changes, owner password changes, admin reset and mobile layout. Do not mark browser testing complete until actually run.

- [x] Keep the shared account name synchronized with the owner’s nickname and preserve a member’s separate personal saves when an admin resets the shared account.


## Game editing controls correction (2026-11-28)
- [x] Remove the separate game Access Code feature; game launch should not request a code.
- [x] Keep per-game Set Edit Code / Edit Code as the single code-gated source-editing flow for players.
- [x] Restore the administrator Edit button while Admin Panel is unlocked, using administrator-verified source read/update RPCs.
- [ ] Browser-test player code entry/edit/save, admin direct edit/save, and normal game launch without an access-code prompt.


## User Data status and live presence (2026-11-28)
- [x] Show Signed in / Signed out next to each player ID using shared-account membership or a non-anonymous Auth identity.
- [x] Show the number of linked Auth identities sharing each shared save owner.
- [x] Track active website viewing with authenticated 30-second heartbeats and a 90-second freshness window; refresh User Data every 15 seconds while open.
- [ ] Browser-test presence across multiple devices, inactive/closed tabs, and mobile layout.


### User Data display-name follow-up — 2026-11-28
- [x] Include the signed-in player's display name in User Data: shared-account username for shared members, otherwise profile nickname when available.
- [x] Show shared-account connection count only when a shared account is linked, alongside the name and viewing status.
- [ ] Browser-test signed-in names, members sharing one account, signed-out users, and live status refresh.


## Site-wide live announcements (2026-11-28)
- [x] Add an Announcements tab to the Admin Panel / Game Manager.
- [x] Let the admin send or clear a persistent announcement for everyone, capped at 500 characters.
- [x] Display the message in a large banner below the site header on every page.
- [x] Deliver changes to already-open pages through Supabase Realtime without a page refresh, with a 5-second REST fallback if Realtime is unavailable.
- [x] Restrict announcement writes to an admin-verified RPC and allow visitors read-only access under RLS.
- [ ] Browser-test delivery across multiple already-open sessions, clear/replace, reconnect/fallback, and mobile layout.


## Admin Panel and administrator allowlist (2026-11-28)
- [x] Rename the unlocked Game Access tab to Admin Panel.
- [x] Move Manage Locks and Lock Admin controls into Admin Panel.
- [x] Add an Admin Panel sub-tab for managing approved administrators by 15-digit Account ID.
- [x] Resolve public Account IDs to Auth UUIDs server-side; keep the allowlist private and editable only by the primary administrator.
- [x] Extend administrator-only RPC checks and RLS policies to recognize approved secondary admins.
- [x] Add per-browser Auto Panel Sign-In toggle; on refresh, check the signed-in identity against the server-side allowlist before unlocking.
- [ ] Browser-test adding/removing admins, refresh with auto sign-in enabled/disabled, non-admin rejection, and secondary-admin permissions on desktop/mobile.


## Public Information page (2026-11-28)
- [x] Add a public Information navigation tab and visitor page.
- [x] Add an Admin Panel → Information editor with persistent Supabase storage, character counter, publish, and reload actions.
- [x] Restrict publishing to server-verified site admins; visitors receive read-only content rendered as plain text.
- [x] Add Information Tab to Manage Locks, including timed lock and global unlock controls; seed the shared lock row as unlocked.
- [x] Verify database RLS/grants, admin RPC permissions, non-admin rejection, rollback-only admin write, lock row presence, inline JavaScript syntax, and unique HTML IDs.
- [ ] Browser-test editing/publishing, public refresh on open pages, lock/unlock/timer behavior, and responsive mobile/desktop layout.


## 2026-11-28 — Small Games page update

- [x] Add one visual empty-game placeholder after the published game cards, including the no-games state.
- The placeholder is not a database game and does not change game counts, IDs, save data, or lock settings.
- Commit on main: 2a967d549d776d7cb2d4f00ef68c1289e4e3915f.
- Browser/mobile appearance remains unverified.


## Completed — 2026-11-28
- [x] Add Game button and creation flow in Admin Panel → Games; creates a published starter record and opens the admin editor. Frontend commit: 21f703c8cce617a1f7280f232e7e2f93f9601df8. Browser testing remains pending.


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


## 2026-11-28 — Clicker career balance adjustment

- Contributor: Hunter (ChatGPT-assisted). Target: shared Supabase project, game `clicker_mx111eko`.
- [x] Reduce all career payouts to 20% of their previous values.
- [x] Increase paid career unlock prices by 150% (2.5x); keep the starter career free.
- [x] Verify the updated career definitions by reading back the live game source and confirming old representative values are absent.
- [ ] Browser-test career cards, payout amounts, unlock thresholds and cloud-save regression. No player data was reset or modified.
- Next: reload Clicker and perform the browser checks without using real-player resets.


## 2026-11-28 — Clicker Investments usability follow-up

- [x] Move the **Invest Cash** panel above Invested Principal, Total Profit Earned, and Current Return Rate.
- Contributor: Hunter (ChatGPT-assisted). Target: shared Supabase game source, `clicker_mx111eko`.
- [x] Verify the live source order with SQL read-back.
- [ ] Browser-test mobile/desktop layout, invest amount, Invest Maximum, Withdraw All, and cloud-save regression.
- Next: visually verify the updated Investments page in Clicker. No player data was reset or modified.


## 2026-11-28 — Clicker upgrade catalog expansion

- [x] Add 300 distinct purchasable upgrades, with costs spanning $15,000 to $1 trillion.
- [x] Add five upgrade categories: career pay, business income, investment returns, global income, and business purchase discounts (60 upgrades per category).
- [x] Preserve the four previous upgrade IDs/effects for existing save compatibility.
- [x] Verify catalog count, price endpoints, category distribution, and live source hooks with SQL read-back.
- [ ] Browser-test upgrade display, purchase/effect calculations, mobile layout, cloud autosave, and persistence after reload.
- Contributor: Hunter (ChatGPT-assisted). Target: shared Supabase game source, `clicker_mx111eko`. No player saves or schema modified.
- Next: reload Clicker and verify the upgrade page and a test purchase.


## 2026-11-28 — Clicker high-tier upgrade strength

- [x] Scale upgrade power with its position on the existing price curve so $1M–$1T upgrades provide substantially larger effects.
- [x] Make upgrade descriptions show the actual scaled bonus for each purchase.
- [x] Apply scaled effects to careers, businesses, investment returns, global income, and business discounts; cap discounts at 90%.
- [x] Preserve legacy upgrade IDs/effects and existing save structure.
- [x] Verify updated effect formulas and legacy save compatibility in the live source.
- [ ] Browser-test high-tier cards, actual purchases, effect calculations, mobile rendering, and cloud save/reload.
- Contributor: Hunter (ChatGPT-assisted). Target: shared Supabase game source, `clicker_mx111eko`. No player saves or schema modified.
- Next: reload Clicker and test high-tier upgrades in-browser.


## 2026-11-28 — Clicker career catalog expansion

- [x] Add 300 additional careers (309 total), with prices from $500,000 to $1 quadrillion.
- [x] Generate 300 distinct industry/role combinations.
- [x] Scale each new career's work payout to 0.4% of its unlock price before existing career/global bonuses.
- [x] Preserve the original nine career indices and existing save format.
- [x] Verify catalog hooks, count, unique names and price/pay endpoints using live source read-back and SQL calculations.
- [ ] Browser-test careers list, unlock, equip, work payout, mobile layout, autosave and reload persistence.
- Contributor: Hunter (ChatGPT-assisted). Target: shared Supabase game source, `clicker_mx111eko`. No player saves or schema modified.
- Next: reload Clicker and test a new career purchase and save/reload.


## 2026-11-28 — Clicker career progression ordering fix

- [x] Sort career cards by ascending unlock price, then payout, without changing career array indices.
- [x] Normalize paid career payouts to 0.4% of unlock cost; preserve the free starter payout at $288.
- [x] Verify source hooks and sample non-decreasing payout progression with SQL read-back.
- [ ] Browser-test card order, unlock/equip, payout and cloud save/reload.
- Contributor: Hunter (ChatGPT-assisted). Target: shared Supabase game source, `clicker_mx111eko`. No player saves or schema modified.
- Next: reload Clicker and visually verify the career list.


## 2026-11-28 — Clicker per-career payout upgrades

- [x] Add repeatable upgrades to each unlocked career.
- [x] Set the first upgrade price to 25% of the career's original unlock price; compound each subsequent price by 18%.
- [x] Increase that career's base paycheck by 10% per upgrade level and apply it to the displayed and actual work payout.
- [x] Persist per-career upgrade levels through the existing cloud snapshot/restore format while keeping older saves compatible.
- [x] Verify live source formulas, UI hooks, paycheck use, save/restore hooks and JavaScript syntax.
- [ ] Browser-test buying upgrades, work payouts, and cloud save/reload. No player save rows or schema were modified.
- Contributor: Hunter (ChatGPT-assisted). Target: shared Supabase game source, `clicker_mx111eko`.
- Note: the free Burger Flipper uses a $1,000 minimum first-upgrade price because 25% of its $0 unlock price would otherwise be free.
- Next: reload Clicker and test an upgrade on an owned career.


## 2026-11-28 — Clicker investment rate increase

- [x] Increase base investment return from 1% to 3% every 30 seconds.
- [x] Keep the legacy Strategy upgrade as a 50% bonus over base (4.5% total) and preserve additive investment-upgrade bonuses.
- [x] Verify the updated live formula and absence of the old formula by SQL read-back.
- [ ] Browser-test displayed return, investment earnings, and cloud save/reload. No player save rows or schema were modified.
- Contributor: Hunter (ChatGPT-assisted). Target: shared Supabase game source, `clicker_mx111eko`.
- Next: reload Clicker and verify the 3% return in-game.


## 2026-11-28 — Clarify continuous investment payouts

- [x] Keep investment earnings accruing in tiny increments on the existing approximately 1 ms game tick; no 30-second lump-sum payout.
- [x] Clarify dashboard text: 3% per 30-second rate period, paid continuously.
- [x] Verify the live source retains `setInterval(gameTick,1)` and both labels are updated. No player save rows or schema changed.
- [ ] Browser-test visible balance increments and earnings. Contributor: Hunter (ChatGPT-assisted). Target: shared Supabase game source.
- Next: reload Clicker and watch the invested balance accrue continuously.


## 2026-11-28 — Clicker 2,000-business expansion

- [x] Add 2,000 additional businesses across 50 industries × 40 business models (2,008 total including the original eight).
- [x] Price new businesses geometrically from $1 to $1 octillion (10^27, U.S. short scale).
- [x] Set each new business's base passive income to 0.05% of its purchase price per second.
- [x] Preserve the original eight business indices and existing save compatibility; sort only the rendered card list.
- [x] Update Businesses page description and precision for low-value passive income.
- [x] Update the live Clicker source in shared Supabase; no player saves or schema changed.
- [ ] Browser-test list ordering, purchases, income, mobile layout, and cloud save/reload.
- Contributor: Hunter (ChatGPT-assisted). Target: shared Supabase game `clicker_mx111eko`.
- Next: reload Businesses and test an early purchase and a high-tier card without resetting real-player progress.


## 2026-11-28 — Clicker business payout and scale correction

- [x] Extend generated-business price progression from $1 to $1 decillion (10^33, U.S. short scale).
- [x] Increase generated-business base income to 1% of purchase price per second, with a $1/second minimum.
- [x] Preserve the original eight business indices, generated-business indices, existing save format and player progress.
- [x] Verify live source contains the decillion and updated payout formulas, removes the old formulas, and retains cloud load/save hooks.
- [ ] Browser-test first-business payout, purchases, higher-tier passive income, mobile layout and cloud save/reload.
- Contributor: Hunter (ChatGPT-assisted). Target: shared Supabase game `clicker_mx111eko`; no player saves or schema modified.
- Next: reload Businesses and verify the first business pays at least $1/second.


## 2026-11-28 — Clicker 800-business catalog

- [x] Reduce generated businesses from 2,000 to 792, retaining the original eight for 800 total.
- [x] Spread the $1 to $1 decillion progression across 792 generated businesses; keep the existing 1% purchase-price-per-second payout and $1/second minimum.
- [x] Preserve original business indices, existing save format, and cloud load/save handlers.
- [x] Update the Businesses page description and verify count, endpoints, payout endpoints, and cloud hooks by SQL read-back.
- [ ] Browser-test business listing, purchases, passive income, and cloud save/reload. No player save rows or schema were modified.
- Contributor: Hunter (ChatGPT-assisted). Target: shared Supabase game clicker_mx111eko.
- Next: reload Businesses and verify the 800-entry progression without resetting real-player progress.


## 2026-11-28 — Clicker business price/payout progression repair

- [x] Fix independent price and income curves that allowed cheap businesses to pay disproportionately high income.
- [x] Set the first ten generated payouts to $1, $10, $30, $60, $100, $150, $250, $400, $600, and $1,000 per second.
- [x] Scale later payouts geometrically and set every generated purchase price to 1,000 times its base per-second income, retaining the $1 decillion top price.
- [x] Preserve original business indices, 800 total catalog entries, save compatibility, and player progress.
- [x] Verify live source formula and page description through SQL readback; no schema or player-save changes.
- [ ] Browser-test early and later business cards, purchase price, passive income, and cloud save/reload.
- Contributor: Hunter (ChatGPT-assisted). Target: shared Supabase game clicker_mx111eko.
- Next: reload Businesses and verify the tier progression without resetting player progress.


## 2026-11-28 — Clicker business prices linked to income

- [x] Set every business's base purchase price to 25× its base income per second, including all eight original and 792 generated businesses.
- [x] Keep income tiers and business indices unchanged; preserve existing save compatibility.
- [x] Retain 1.2× repeat-purchase pricing (20% increase for each additional copy) and existing upgrade/discount multipliers.
- [x] Update the Businesses page price-range description and verify formulas/endpoints by SQL readback.
- [ ] Browser-test early and high-tier cards, repeat-purchase pricing, income, and cloud save/reload. No player save rows or schema were modified.
- Contributor: Hunter (ChatGPT-assisted). Target: shared Supabase game `clicker_mx111eko`.
- Next: reload Businesses and verify a purchase plus the increased next-copy price without resetting player progress.


## 2026-11-28 — Clicker marketplace expansion

- [x] Add a separate Marketplace navigation tab and page; preserve all existing game pages and IDs.
- [x] Generate 10,000 unique catalog entries across 10 real-world product categories.
- [x] Add rarity tiers, search, category/rarity filters, sorting, pagination, and inventory view.
- [x] Add estimated real-world unit prices and estimated worldwide quantities for products, including apples, iPhones, and Tesla models.
- [x] Add bulk purchase/sale quantities: 1, 100, 1,000, 10,000, 100,000, and 1,000,000; cap purchases by available stock/cash and sales by owned quantity.
- [x] Make purchases reduce remaining market stock and move per-player prices through supply/demand; credit sale proceeds to cash.
- [x] Persist marketplace inventory and market state through the existing version-1 cloud save format; preserve backward compatibility and include inventory value in net worth.
- [x] Update live Clicker source in shared Supabase. No player saves or schema changed.
- [x] Verify JavaScript syntax, exactly 10,000 unique generated items, 10 categories, example global quantity totals, bulk sizes, and save/restore integration.
- [ ] Browser-test marketplace UI, all bulk sizes, buy/sell limits, price changes, mobile layout, and cloud save/reload.
- Contributor: Hunter (ChatGPT-assisted). Target: live shared Supabase game `clicker_mx111eko`.
- Note: worldwide quantities and retail values are labeled estimates; the market simulation is per player, not a shared global player-to-player market.
- Next: reload Clicker → Marketplace and test purchases/sales without resetting real-player progress.


### Clicker marketplace catalog redesign — 2026-11-28

- Contributor: Hunter (ChatGPT-assisted). Target: shared Supabase game `clicker_mx111eko`; main documentation.
- [x] Replace the repetitive visible catalog with 10,000 uniquely named listings split evenly across 2,500 cars, 2,500 food products, 2,500 furniture items, and 2,500 other goods.
- [x] Use approximate U.S. retail price baselines; single banana $0.22 and a bunch of about six $3.
- [x] Preserve legacy marketplace IDs 0–9,999 and append new catalog IDs 10,000–19,999, keeping old saved inventory references intact.
- [x] Verify catalog counts, unique names, banana prices, JavaScript syntax, and cloud persistence hooks.
- [ ] Browser-test marketplace rendering, filters, trading, bulk sizes, old inventory, and save/reload. Phase 0 remains the first unfinished roadmap phase; this task does not close its release gate.


## 2026-11-28 — Clicker Marketplace removed; Mechanic special job added

- Contributor: Hunter (ChatGPT-assisted). Target: live shared Supabase game `clicker_mx111eko`.
- [x] Remove the Marketplace navigation item and page, 10,000-item generator, trade controls, market state/inventory code, and marketplace net-worth valuation.
- [x] Add a separate Mechanic Garage page without changing the existing careers array or job indexes.
- [x] Add three selectable illustrated vehicles (Toyota Camry, Ford F-150, Tesla Model 3) and a four-stage repair sequence.
- [x] Pay 30% of current cash when the final repair step is completed; count the job in earned/worked stats.
- [x] Persist active mechanic repair progress and completed-job count in the existing version-1 save snapshot; accept older saves that lack these fields.
- [x] Verify live source readback, JavaScript syntax, absence of marketplace code, cloud hooks, and a $1,000 → $1,300 final-stage payout simulation.
- [ ] Browser-test vehicle selection, repair-step interactions, payout at multiple balances, active-job reload, mobile layout, and cloud save/reload/force-save/reset. Phase 0 remains the first unfinished roadmap phase.
- No player save rows or schema were modified; only the live Clicker game source was updated.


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


### 2026-11-28 — Clicker balance display follow-up

- Contributor: Hunter (ChatGPT-assisted). Target: shared Supabase game `clicker_mx111eko`.
- Fixed the previously reported top-card overflow by compact-formatting the Cash Balance, Net Worth, and Passive Income values and constraining the value text inside each card. The three cards remain in one top row.
- Database read-back and standalone formatter tests passed; actual browser/iPhone rendering remains pending. No player saves or schema changed.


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

- [x] Remove Stocks and Cryptocurrency from the live Clicker game while retaining Investments and Real Estate.
- [x] Convert legacy stock/crypto holdings to cash once at their last saved simulated prices when older saves load; preserve other saved progress and cloud autosave.
- [x] Validate embedded JavaScript syntax and confirm removed market UI/functions are absent. Browser testing remains outstanding.


## 2026-11-29 — URL Runner YouTube embed fix (development only)
- Contributor: Hunter (ChatGPT-assisted). Target: `development` branch; no merge or deployment.
- Updated `index.html` URL Runner so standard YouTube watch links, youtu.be short links, Shorts, live links, embed links, and playlist URLs are converted to YouTube's official privacy-enhanced `youtube-nocookie.com` embed player. Other website URLs continue loading unchanged.
- Added the iframe permissions needed for normal YouTube playback (encrypted media, picture-in-picture, fullscreen, and related features) and clarified that owner-disabled embeds, age/account/region restrictions, and other sites' frame policies may still require opening a new tab. No proxy or restriction bypass was added.
- Verification: read the updated file back from GitHub; JavaScript syntax checks passed for both inline scripts; five URL-conversion cases passed (watch, youtu.be, Shorts, live, playlist); non-YouTube URLs correctly remain unconverted.
- Not verified: actual playback in a real browser, videos that disallow embedding, school/network filtering, and mobile layout. No main-branch application code, Supabase data, player data, or deployment was changed.
- Next: preview on the development branch and test a public embeddable YouTube video plus a video that disallows embedding. Only merge/deploy after explicit approval.


## 2026-11-29 — Game description editor restoration release

- [x] Restore Game Description in the shared Admin Edit and per-game Edit Code editor.
- [x] Prefill the existing description and enforce a 2,000-character limit.
- [x] Save descriptions through distinct administrator-checked and game-edit-code-checked RPC paths.
- [x] Update the Games Library card after a successful description save.
- [x] Apply and verify the required Supabase functions and least-privilege grants.
- [x] Commit the focused frontend change to `main` rather than merging the divergent development branch and its unrelated changes.
- [ ] Verify both editor flows and the updated card in a real browser after the live site refreshes.

Contributor: Hunter (ChatGPT-assisted). Target: main and shared Supabase project `pqlywqqkdawrpxabnfmt`. Frontend commit `32f94975932ab62a3f6db2f917be5d58b8e5aabf`; SQL file commit `9bcba57eec094d6f3e0bd1028b162ed249f5ae54`. Static JavaScript and database permission checks passed; real browser test remains pending.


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


## 2026-11-29 — Problem report identity and password visibility

- [x] Capture each new report's 15-digit public Account ID server-side from the authenticated player profile.
- [x] Display the reporter Account ID in Admin Panel → Problem Reports; mark historical reports without an ID as older/unavailable.
- [x] Add Show/Hide for the shared-account password field in Settings → Profile, keep the just-entered value available after successful create/join/update, and clear it when the profile window closes.
- [x] Apply the additive Supabase migration without changing existing reports or player data.
- [ ] Verify the report and Settings interactions in a real browser after Pages deployment.

Contributor: Hunter (ChatGPT-assisted). Target: main and shared Supabase project `pqlywqqkdawrpxabnfmt`. Frontend commits: `9b481e22fb36b63d0116912f3565e00de75570c6`, `410bd0f97f09190074f54cd66f93687c8f24b0e4`; SQL source commit: `2adc2174d1b514d7698c9f8183726aa228624576`. Migration applied successfully; browser test and Pages deployment confirmation remain outstanding.


## 2026-11-29 — Profile rollback and guest game launch

- [x] Remove the recently added Account ID and shared-account controls from Settings → Profile while retaining nickname editing.
- [x] Remove the sign-in requirement from game launching; use the existing anonymous visitor identity for game access and saves.
- [x] Preserve unrelated games, descriptions, admin controls, and all player/save/database data.
- [x] Validate inline JavaScript syntax, duplicate HTML IDs, and a mocked anonymous-player game launch.
- [ ] Confirm the published Pages site refreshes and test an actual guest launch in a browser.

Contributor: Hunter (ChatGPT-assisted). Target: main. Frontend commit: 5e69a972ce7ca80a4cc57bfef76f13f5ba48c206. No database changes or data deletion/reset.


## 2026-11-29 — Restore player registration and 15-digit Account IDs

- [x] Identify and repair the missing server-side Account ID assignment that caused fresh player profile registration to fail.
- [x] Apply a private 15-digit sequence and BEFORE INSERT trigger for new player profiles.
- [x] Track the applied SQL in `database/restore_15_digit_player_account_ids.sql`.
- [x] Verify the signup/profile trigger path in a rolled-back synthetic Auth-user transaction and confirm the generated ID is exactly 15 digits.
- [x] Revalidate application JavaScript syntax, inline button-handler references, and duplicate HTML IDs.
- [ ] Test fresh visitor registration, ID display/copy, nickname saving, game launch, and autosave in a real browser.
- [ ] Re-establish Admin Panel access only after explicit direction; admin rows were intentionally deleted at the user's request.

Contributor: Hunter (ChatGPT-assisted). Target: main and shared Supabase project `pqlywqqkdawrpxabnfmt`. SQL migration commit: `a2afe30b1f282b3dd9064d30ec1c148ff4041f8c`.


- [x] Recover mobile/browser game launches when a stale deleted Auth session causes `player_profiles_user_id_fkey`; replace only the stale visitor session and retry registration. Live mobile browser verification remains outstanding.


### 2026-12-03 — Admin Panel reauthentication published to main

- Contributor: Hunter (ChatGPT-assisted). Target: main. Commit: `0e1e96a5258374fceca805058e2f742951fb15d0`.
- Admin Panel now requires access code `01000010` on every entry for all administrators, including the primary administrator. Auto-unlock and saved admin-session restoration are disabled; server-side allowlist validation remains required.
- Syntax and static security-path checks passed. Browser testing remains pending.
