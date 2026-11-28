create or replace function private.set_game_source_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $function$
begin
  new.source_updated_at := pg_catalog.clock_timestamp();
  return new;
end;
$function$;
