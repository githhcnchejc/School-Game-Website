# Bright Bee Spelling Bee — review branch

- Review branch: `bright-bee-review`
- URL Runner homepage is unpublished on this branch; original source is preserved as `url-runner-archive.html`.
- Browser-only spelling game: word banks, speech narration, replay, Enter submit, character feedback, local progress, solo Type Racer.
- Supabase account panel now uses email/password Auth; email is private and nickname is public display name. Existing DevHub accounts remain separate pending a deliberate account-ID integration.
- Game now reads shared leaderboard stats and display names, submits practice answers to the Edge Function, and includes server-checked admin leaderboard stats.
- Added Edge Function source: `supabase/functions/bright-bee-score/index.ts`. It checks the authenticated user, allowed word/difficulty entries, and awards shared stats/coins server-side. Race metrics are range/plausibility checked but not cheat-proof.
- Added proposed stats, race-result, and matchmaking tables in `supabase/migrations/20261228090000_bright_bee_stats.sql`.
- Online Type Racer matchmaking, synchronized race start/progress/results and admin management controls are still incomplete. Schema is staged but no queue endpoint/UI has been wired yet.
- Migration and Edge Function are review artifacts only; neither has been applied/deployed to live Supabase. GitHub Pages deployment is not changed.
- No Windows Electron work is included.
