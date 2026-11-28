create or replace function public.check_site_admin_access()
returns boolean language sql stable security definer set search_path=''
as $$ select private.is_site_admin(); $$;
revoke all on function public.check_site_admin_access() from public,anon;
grant execute on function public.check_site_admin_access() to authenticated;
