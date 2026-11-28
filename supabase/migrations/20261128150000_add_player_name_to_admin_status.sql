drop function if exists public.admin_list_player_status();

create function public.admin_list_player_status()
returns table (
  user_id uuid,
  public_id bigint,
  is_signed_in boolean,
  display_name text,
  account_connections integer,
  is_viewing boolean
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if auth.uid() is distinct from '8a810190-e5e0-4c27-a4fc-d63df4ff7149'::uuid then
    raise exception 'Administrator access required';
  end if;

  return query
  select
    p.user_id,
    p.public_id,
    (m.user_id is not null or coalesce(not u.is_anonymous,true)) as is_signed_in,
    case when m.user_id is not null then a.username else p.nickname end as display_name,
    case when m.user_id is null then 0
         else (select count(*)::integer from private.player_account_members cm where cm.owner_id=m.owner_id)
    end as account_connections,
    coalesce(pr.last_seen_at > now() - interval '90 seconds',false) as is_viewing
  from public.player_profiles p
  left join private.player_account_members m on m.user_id=p.user_id
  left join private.player_shared_accounts a on a.owner_id=m.owner_id
  left join auth.users u on u.id=p.user_id
  left join private.player_presence pr on pr.user_id=p.user_id
  order by p.created_at desc,p.user_id asc;
end;
$$;

revoke all on function public.admin_list_player_status() from public, anon;
grant execute on function public.admin_list_player_status() to authenticated;
