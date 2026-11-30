-- Add linked-account and currently-online counts to the shared-account details RPC.
-- Counts distinct player profiles, excluding the signed-in profile.
create or replace function private.get_shared_player_account_state()
returns jsonb
language sql
stable
security definer
set search_path to ''
as $function$
  with account as (
    select a.owner_id, a.username
    from private.player_shared_accounts a
    where a.owner_id = private.current_player_account_owner()
  ),
  connected as (
    select a.owner_id as user_id
    from account a
    union
    select m.user_id
    from private.player_account_members m
    join account a on a.owner_id = m.owner_id
  ),
  counts as (
    select
      count(*) filter (where c.user_id <> (select auth.uid()))::integer as connections,
      count(*) filter (
        where c.user_id <> (select auth.uid())
          and p.last_seen_at > now() - interval '90 seconds'
      )::integer as online_connections
    from connected c
    left join private.player_presence p on p.user_id = c.user_id
  )
  select coalesce(
    (
      select jsonb_build_object(
        'username', a.username,
        'owner', (a.owner_id = (select auth.uid())),
        'connections', c.connections,
        'online_connections', c.online_connections
      )
      from account a cross join counts c
    ),
    jsonb_build_object(
      'username', null,
      'owner', false,
      'connections', 0,
      'online_connections', 0
    )
  );
$function$;
