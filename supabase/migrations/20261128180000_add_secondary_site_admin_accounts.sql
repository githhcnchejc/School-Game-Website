create table if not exists private.site_admins (
  user_id uuid primary key references auth.users(id) on delete cascade,
  public_id bigint not null unique references public.player_profiles(public_id) on delete cascade,
  created_at timestamptz not null default now(),
  created_by uuid references auth.users(id)
);
alter table private.site_admins enable row level security;
revoke all on private.site_admins from public, anon, authenticated;
insert into private.site_admins(user_id, public_id, created_by)
select p.user_id, p.public_id, p.user_id from public.player_profiles p
where p.user_id = '8a810190-e5e0-4c27-a4fc-d63df4ff7149'::uuid
on conflict (user_id) do nothing;
create or replace function private.is_site_admin()
returns boolean language sql stable security definer set search_path=''
as $$ select (select auth.uid()) = '8a810190-e5e0-4c27-a4fc-d63df4ff7149'::uuid
 or exists (select 1 from private.site_admins a where a.user_id = (select auth.uid())); $$;
revoke all on function private.is_site_admin() from public, anon;
grant execute on function private.is_site_admin() to authenticated;
create or replace function public.admin_list_site_admins()
returns table(public_id bigint, created_at timestamptz) language plpgsql stable security definer set search_path=''
as $$ begin
 if (select auth.uid()) is distinct from '8a810190-e5e0-4c27-a4fc-d63df4ff7149'::uuid then raise insufficient_privilege using message='Only the primary administrator can manage administrator accounts.'; end if;
 return query select a.public_id,a.created_at from private.site_admins a order by a.created_at;
end $$;
create or replace function public.admin_add_site_admin(target_public_id bigint)
returns jsonb language plpgsql security definer set search_path=''
as $$ declare target_user uuid; begin
 if (select auth.uid()) is distinct from '8a810190-e5e0-4c27-a4fc-d63df4ff7149'::uuid then raise insufficient_privilege using message='Only the primary administrator can add administrators.'; end if;
 if target_public_id is null or target_public_id < 100000000000000 or target_public_id > 999999999999999 then raise invalid_parameter_value using message='Enter a valid 15-digit Account ID.'; end if;
 select p.user_id into target_user from public.player_profiles p where p.public_id=target_public_id;
 if target_user is null then raise no_data_found using message='Account ID not found.'; end if;
 insert into private.site_admins(user_id,public_id,created_by) values(target_user,target_public_id,(select auth.uid())) on conflict(user_id) do nothing;
 return jsonb_build_object('ok',true,'public_id',target_public_id);
end $$;
create or replace function public.admin_remove_site_admin(target_public_id bigint)
returns jsonb language plpgsql security definer set search_path=''
as $$ begin
 if (select auth.uid()) is distinct from '8a810190-e5e0-4c27-a4fc-d63df4ff7149'::uuid then raise insufficient_privilege using message='Only the primary administrator can remove administrators.'; end if;
 if target_public_id = (select p.public_id from public.player_profiles p where p.user_id='8a810190-e5e0-4c27-a4fc-d63df4ff7149'::uuid) then raise insufficient_privilege using message='The primary administrator cannot be removed.'; end if;
 delete from private.site_admins where public_id=target_public_id;
 return jsonb_build_object('ok',true);
end $$;
revoke all on function public.admin_list_site_admins() from public,anon;
revoke all on function public.admin_add_site_admin(bigint) from public,anon;
revoke all on function public.admin_remove_site_admin(bigint) from public,anon;
grant execute on function public.admin_list_site_admins() to authenticated;
grant execute on function public.admin_add_site_admin(bigint) to authenticated;
grant execute on function public.admin_remove_site_admin(bigint) to authenticated;
