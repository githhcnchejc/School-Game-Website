-- Assign every player profile a stable, unique 15-digit public account ID.
-- Existing Supabase auth UUIDs and player save ownership remain unchanged.
alter table public.player_profiles
  add column public_id bigint generated always as identity
  (start with 100000000000000 increment by 1 minvalue 100000000000000 maxvalue 999999999999999);

alter table public.player_profiles
  add constraint player_profiles_public_id_unique unique (public_id),
  add constraint player_profiles_public_id_15_digits
    check (public_id between 100000000000000 and 999999999999999);

-- Automatically create a profile for future Supabase Auth users. The trigger
-- runs with the function owner's privileges; direct client execution is denied.
create or replace function private.create_player_profile_for_auth_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $function$
begin
  insert into public.player_profiles (user_id)
  values (new.id)
  on conflict (user_id) do nothing;
  return new;
end;
$function$;

revoke all on function private.create_player_profile_for_auth_user() from public, anon, authenticated;

create trigger create_player_profile_after_auth_signup
after insert on auth.users
for each row execute function private.create_player_profile_for_auth_user();
