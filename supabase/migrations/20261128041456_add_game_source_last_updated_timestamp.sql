alter table public.games add column source_updated_at timestamptz not null default now();

create or replace function private.set_game_source_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $function$
begin
  new.source_updated_at := pg_catalog.now();
  return new;
end;
$function$;

revoke all on function private.set_game_source_updated_at() from public, anon, authenticated;

create trigger games_source_updated_at
before update of code on public.games
for each row
when (old.code is distinct from new.code)
execute function private.set_game_source_updated_at();
