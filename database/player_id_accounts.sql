-- Applied to shared Supabase project pqlywqqkdawrpxabnfmt.
-- This mapping is readable/writable only by the service role Edge Function.
create table if not exists public.player_login_accounts (
  public_id bigint primary key references public.player_profiles(public_id) on delete cascade,
  auth_user_id uuid not null unique references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);
alter table public.player_login_accounts enable row level security;
revoke all on public.player_login_accounts from anon, authenticated, public;
grant all on public.player_login_accounts to service_role;
