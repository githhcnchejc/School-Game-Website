drop function if exists public.set_game_owner_code(text);
drop function if exists private.set_game_owner_code(text);
drop function if exists private.verify_game_owner_code(text);
drop table if exists private.game_owner_code_attempts;
drop table if exists private.game_owner_code_settings;
