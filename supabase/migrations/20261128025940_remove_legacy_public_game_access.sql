drop function if exists public.get_game_access_enabled(text);
drop function if exists public.verify_game_access_code(text,text);
drop function if exists public.set_game_access_code(text,text,boolean);
drop table if exists public.game_access_attempts;
drop table if exists public.game_access_settings;