-- Restore automatic 15-digit Account ID assignment for every new player profile.
-- The Auth signup trigger inserts only user_id, so this BEFORE INSERT trigger
-- assigns a unique public ID before the NOT NULL / 15-digit constraints run.

create sequence if not exists private.player_public_id_seq
  as bigint
  minvalue 100000000000000
  maxvalue 999999999999999
  start with 100000000000000
  increment by 1
  no cycle;

create or replace function private.assign_player_public_id()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  new.public_id := nextval('private.player_public_id_seq'::regclass);
  return new;
end;
$$;

drop trigger if exists assign_player_public_id_before_insert on public.player_profiles;
create trigger assign_player_public_id_before_insert
before insert on public.player_profiles
for each row
execute function private.assign_player_public_id();

notify pgrst, 'reload schema';
