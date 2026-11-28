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
- [ ] Display optional public access code where applicable (coordinate Phase 7).
- [x] Show Request to Publish as clearly disabled until the Phase 6 moderation workflow is ready.
- [x] Store private drafts in Supabase under creator ownership. The draft UUID remains stable when edited; public games and gameplay progress are not modified by draft edits.
- [x] RLS: creator-only read/write/delete, with designated admin read access. Preview iframe has scripts only, no same-origin permission, and receives no site credentials.
- [ ] Browser-test draft persistence, editing, non-admin access, mobile preview and cloud-save integration. SQL RLS isolation test passed inside a rolled-back transaction using existing accounts; JavaScript syntax check passed.

## Phase 6 — Publishing requests and moderation (request 2, part B)
- [ ] Submissions appear automatically in admin Requests tab with creator, game, version, date and review preview.
- [ ] Yes/No approval and rejection; rejection requires explanatory description, visible to creator.
- [ ] Approval makes selected revision eligible for public publication; publish when requested/approved according to owner workflow.
- [ ] Track pending/approved/rejected status, reviewer, timestamps; prevent duplicate/stale requests and unreviewed revisions becoming public.
- [ ] Test creator submits, admin reviews, public visibility, rejection/resubmission and unauthorized actions.

## Phase 7 — Game passwords and access management (request 3)
- [ ] Admin Passwords tab; generate/assign/manage stable game access codes; users can request codes without admin access.
- [ ] Admin can approve/send code to requesting user; saved code remains stable unless explicitly rotated by admin.
- [ ] Owners update approved creations through Creator, respecting reviewed public revisions.
- [ ] Clarify public share codes versus restricted access credentials; enforce restricted access on server/RLS, never expose codes or private game source through public API; store credential verifiers securely, rate-limit checks, implement revocation and rotation.
- [ ] Test request, grant, reload, code stability, manual rotation, invalid code, unauthorized reads and owner edit workflow.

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
- [ ] YouTube: use supported official embeds for embeddable videos, with clear unsupported-content fallback.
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
- [x] Added the Game Creator navigation tab and editor for title, description, HTML source, HTML upload, save, edit, delete and isolated preview. Publishing request remains disabled pending Phase 6.
- [x] SQL RLS test passed in a rolled-back transaction using two existing player identities and the admin identity: another player could not read or update the draft; owner and admin could read it. No test account or persistent test draft was created.
- [x] Application JavaScript syntax check passed. Code is limited to one HTML file with embedded CSS/JavaScript (200 KB); other language runtimes are not enabled.
- [ ] Interactive browser, mobile and real draft persistence tests remain pending. Phase 0 autosave release-gate testing also remains open.
- Next: Phase 6 publishing requests and admin moderation; then Phase 7 access-code management and server-side enforcement.
