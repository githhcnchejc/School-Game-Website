# Permanent game development rules

- All current and future games must implement automatic cloud gameplay persistence using the existing Supabase player identity and `player_game_data` table (one row per user ID and game ID).
- Start from `templates/game-with-autosave.html`. Adapt snapshot, restore and reset to include all meaningful game-specific progress (money, inventory, location, scores, levels, achievements, collectibles, etc.). Never save credentials.
- Load using `devhub:load` before gameplay begins; restore the returned snapshot and generation. Do not overwrite cloud data if loading fails. Same-origin browser tabs share the existing player session; clearing browser storage or using another browser may create a new anonymous identity.
- Every 5 seconds, send changed JSON-object progress via `devhub:save` with requestId and the loaded generation. Use `save_player_game_data` through the host; never write directly or omit generation. Keep Force Save support (`devhub:force-save`, forceId) and report errors; acknowledge success only after the host confirms.
- Handle `devhub:reset` and stale-generation save replies by restoring game defaults and adopting the new generation. Ignore pending replies from older generations. Never retry an old snapshot after reset.
- Preserve the iframe sandbox; never send Supabase credentials into a game. Host validates message source and derives user/game ID itself. RLS must isolate players; admin reset privileges must remain restricted.
- Store game source in Supabase for both published and unpublished games; publication must not determine whether progress is saved. Preserve game IDs across edits and publication changes.
- Preserve existing gameplay and design. Before completing a game, test two distinct users, changed/unchanged autosave, reopen in a second tab, force save, private draft persistence, admin reset while open, and stale-generation rejection. Record actual results and blockers in PROJECT_CONTEXT.md.
- Never deploy, merge into a deployment branch, or change live game code/schema without explicit authorization. Use a separate development branch and obtain approval before deployment.

## Roadmap workflow
Read PROJECT_CONTEXT.md, ROADMAP.md and DEVELOPMENT_LOG.md before changes. Resume first unfinished task; one phase at a time, branch from latest approved integration base. Record actual tests, blockers, commits and next step; update all three documents after work. Never merge/deploy without explicit permission. Treat feature requirements as plans, not completed implementation.

Read documentation on main by default; Phase 0 website changes are on gameplay-persistence-standard. Keep main documentation current; do not merge application code or deploy without permission.

## Updated branch workflow
Use the existing `development` branch for coding/testing and `main` for approved production changes. Do not create additional branches unless explicitly requested. Before changing application code on main, check automatic deployment implications and obtain permission if deployment would result. Keep main documentation current.


- Each published game has its own unique, administrator-configured editing code. The admin sets or replaces codes per game in the Games Manager; duplicate code values across games are rejected. Store only bcrypt hashes in the private schema; never expose hashes or add direct client table grants.
- Players may enter a game's editing code from its **Edit Code** button to load and update that game's source. The administrator also has a separate direct **Edit** button while the Admin Panel is unlocked; its read/update RPCs must verify the administrator UUID server-side. Do not add a separate game Access Code feature or gate game launching behind a code. Source edits may update only `games.code` and the game announcement, preserving game IDs, publication metadata, and player save rows. Keep any unrelated Game Save Code feature separate.


## Shared player-account rules

- Shared accounts use a unique 3–15 character username and a 5–15 digit numeric password. Store the password only as a bcrypt hash in the private schema; never expose the hash or allow direct client table access.
- A player entering an existing username must pass server-side verification before their auth UUID is mapped to that account's save owner. All game progress reads, generation checks and writes must resolve through the trusted account-owner mapping.
- Leaving a shared account removes only that membership mapping; never delete either player's original profile or saved data. A member changing their nickname leaves the shared account first.
- Numeric credentials are low-entropy: enforce per-username throttling and do not describe them as equivalent to strong passwords.

- Shared account owners may rename their shared username from Profile without exposing or changing the password. When an admin resets a shared member, reset only the shared owner’s save rows; preserve the member’s separate pre-existing personal saves.


## User Data status and presence

- The administrator User Data panel shows each player's signed-in state and display name (shared-account username for shared members, otherwise their profile nickname), shared-account connection count when applicable, and whether that player is currently viewing the website.
- Signed in means an active shared-account membership or a non-anonymous Auth identity. An anonymous player without a shared-account membership is Signed out.
- Shared-account connections count distinct player Auth identities mapped to the shared save owner (browser/device identities, not tabs). Do not expose passwords or private membership tables.
- Presence uses an authenticated heartbeat every 30 seconds. A player is currently viewing only while their last heartbeat is within 90 seconds. Refresh the admin list while User Data is open.
- Presence storage has RLS enabled and no direct client grants. The heartbeat derives identity from auth.uid(); the status RPC verifies the designated admin UUID.


## Site-wide live announcements

- The Admin Panel → Game Manager → Announcements tab controls one persistent site-wide announcement (maximum 500 characters). It appears as a large banner immediately below the site header for every visitor and remains until an administrator clears or replaces it.
- Announcement updates use Supabase Realtime Postgres Changes on public.site_announcements. The page loads the current announcement on startup and uses a 5-second REST polling fallback only if Realtime is unavailable.
- Keep public announcement reads limited to the message row. Direct table writes are revoked; public.admin_set_site_announcement(text) must verify the designated administrator UUID server-side. Never expose service-role credentials.
- Browser-test live delivery to already-open tabs, initial load, clear/replace, reconnect/fallback, and mobile layout before claiming end-to-end validation.


## Site administrator allowlist

- The unlocked navigation tab is named Admin Panel. Its Games and Announcements sections remain available, and its Admin Panel section manages additional administrators.
- The primary administrator can add/remove existing players by their 15-digit public Account ID. The database resolves that ID to the associated Auth UUID; never trust a client-supplied UUID or treat entering an ID alone as authorization.
- Administrator membership is stored privately in private.site_admins. The table has RLS enabled and no direct client grants. public.admin_add_site_admin, public.admin_remove_site_admin, and public.admin_list_site_admins are restricted to the primary administrator.
- private.is_site_admin() is the shared server-side authorization check used by administrator-only RPCs and RLS policies. Preserve the primary administrator as the root authority; secondary admins must not be able to add/remove other admins.
- The Auto Panel Sign-In toggle is a per-browser preference. When enabled, the frontend checks the current authenticated player's ID against the server allowlist on page load; it never grants privileges from localStorage alone. When disabled, an approved admin can manually unlock from the current signed-in identity.
- Manage Locks and Lock Admin controls live inside Admin Panel. Do not leave duplicate unlocked-state controls on the Games page.
- Test admin grant/revoke, refresh with auto enabled/disabled, non-admin rejection, and secondary-admin server permissions before claiming browser validation.
- When Auto Panel Sign-In is enabled, persist the authorized Auth refresh session in the browser and refresh it on reload before checking the allowlist. Turning the toggle off must clear the persisted admin session. Never persist this session when the toggle is off.


## Contributor tracking (required)

Hayley and Hunter both work on this project, sometimes through their own ChatGPT accounts. Attribute work to the person directing it, not the shared GitHub connector's commit identity.

- Use `Hayley`, `Hunter`, `Hayley + Hunter`, or `Unverified` as the contributor label. Never guess based on commit author, file name, or game ownership; if the person is not established in the conversation, ask or mark Unverified.
- Every new PROJECT_CONTEXT.md and DEVELOPMENT_LOG.md entry must include date, contributor, target (main / development / shared Supabase), changes, actual testing, blockers, and next step. Note AI assistance where relevant.
- Example: `2026-11-28 | Hayley (ChatGPT-assisted) | Shared Supabase | Clicker cloud autosave | Browser test pending`.
- Main is the authoritative shared handoff log. Read the latest main logs even when coding on development. Keep the development branch documentation aware of the same rule; avoid overwriting newer entries from either contributor.
- Default to committing requested website code changes directly to `main`, unless the user explicitly asks for `development` or another branch. Do not merge unrelated development-branch work into main. No additional branches without explicit request. Shared Supabase is live for both branches; explicitly confirm live game or database changes before performing them.
