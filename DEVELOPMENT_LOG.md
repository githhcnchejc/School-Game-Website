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
