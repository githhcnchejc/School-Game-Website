# Bright Bee Spelling Bee — review branch

- Review branch: `bright-bee-review`
- URL Runner homepage is unpublished on this branch; original source is preserved as `url-runner-archive.html`.
- Browser-only spelling game: word banks, speech narration/replay, Enter submit, per-character feedback, local progress, solo Type Racer.
- Email/password account UI, private email and public display-name update through the Edge Function.
- Shared practice score/coin sync and privacy-safe global leaderboard (leaderboard display names are stored separately; private profile rows are not publicly queried).
- Online race lobby/matchmaking, host start, polling, progress sync and race-result submission UI/API are staged.
- Admin stats access calls the existing server-side `check_site_admin_access` RPC before returning stats.
- Edge Function source: `supabase/functions/bright-bee-score/index.ts`; SQL schema: `supabase/migrations/20261228090000_bright_bee_stats.sql`.
- Important limitations: race score inputs are sanity-checked but not fully cheat-proof; the function's answer batch model allows a signed-in client to submit repeated approved words, so production anti-cheat/rate limiting should be tightened. The race lobby is polling-based, and automatic host start/room cleanup/reconnect flows need further testing.
- Migration and Edge Function are review artifacts only; neither has been applied/deployed to live Supabase. GitHub Pages deployment is unchanged.
- No Windows Electron work is included.
- Verification so far: GitHub branch file reads and Supabase schema/policy inspection; no live browser end-to-end tests, migration run, or function deployment.
