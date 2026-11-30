-- Track the internal credential format used by Account ID login.
-- Existing rows stay on the legacy scheme and are upgraded after a successful login.
alter table public.player_login_accounts
  add column if not exists password_scheme text not null default 'legacy';

alter table public.player_login_accounts
  drop constraint if exists player_login_accounts_password_scheme_check;

alter table public.player_login_accounts
  add constraint player_login_accounts_password_scheme_check
  check (password_scheme in ('legacy', 'derived_v1'));
