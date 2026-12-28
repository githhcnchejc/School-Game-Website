# Bright Bee Spelling Bee — review branch

- Review branch: `bright-bee-review`
- Homepage is a lightweight redirect to `games/bright-bee-spelling.html`.
- Former URL Runner homepage is unpublished here and preserved verbatim as `url-runner-archive.html`.
- This is a frontend prototype: word practice, browser speech narration, Enter-to-submit, per-letter feedback, local stats, solo Type Racer, and empty/clearly marked Global tab.
- Account panel is a UI placeholder; it does not create accounts or save passwords.
- Shared leaderboard, server-validated coins/scores, multiplayer matchmaking, admin controls, secure Electron session storage, and updater remain to be implemented and tested.
- `supabase/migrations/20261228090000_bright_bee_stats.sql` is a proposed migration only. It is committed to this review branch and has NOT been applied to the live Supabase project.
- No production deployment or live site changes have been made.
