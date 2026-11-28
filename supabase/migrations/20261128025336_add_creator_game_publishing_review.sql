alter table public.creator_game_drafts
  add column game_id text generated always as ('creator_' || replace(id::text, '-', '')) stored,
  add column revision integer not null default 1,
  add constraint creator_game_drafts_revision_positive check (revision > 0);

alter table public.games
  add column creator_id uuid references auth.users(id) on delete set null;

create or replace function private.bump_creator_game_draft_revision()
returns trigger
language plpgsql
set search_path = ''
as $function$
begin
  new.revision := old.revision + 1;
  new.updated_at := pg_catalog.now();
  return new;
end;
$function$;

revoke all on function private.bump_creator_game_draft_revision() from public, anon, authenticated;

create trigger bump_creator_game_draft_revision
before update on public.creator_game_drafts
for each row execute function private.bump_creator_game_draft_revision();

create table public.creator_game_submissions (
  id uuid primary key default gen_random_uuid(),
  draft_id uuid not null references public.creator_game_drafts(id) on delete cascade,
  creator_id uuid not null references auth.users(id) on delete cascade,
  game_id text not null,
  version integer not null check (version > 0),
  title text not null,
  description text not null default '',
  code text not null,
  language text not null default 'html',
  status text not null default 'pending' check (status in ('pending','approved','rejected','cancelled')),
  submitted_at timestamptz not null default now(),
  reviewed_at timestamptz,
  reviewer_id uuid references auth.users(id) on delete set null,
  review_note text not null default '',
  constraint creator_game_submissions_snapshot_limits
    check (char_length(btrim(title)) between 1 and 80
       and char_length(description) <= 500
       and char_length(code) between 1 and 200000
       and language = 'html'),
  constraint creator_game_submissions_one_version unique (draft_id, version)
);

create unique index creator_game_submissions_one_pending_per_draft
  on public.creator_game_submissions (draft_id)
  where status = 'pending';

create index creator_game_submissions_queue_idx
  on public.creator_game_submissions (status, submitted_at);

alter table public.creator_game_submissions enable row level security;

grant select, insert, update on public.creator_game_submissions to authenticated;

create policy "Creators and admin read submissions"
  on public.creator_game_submissions for select to authenticated
  using (
    (select auth.uid()) = creator_id
    or (select auth.uid()) = '8a810190-e5e0-4c27-a4fc-d63df4ff7149'::uuid
  );

create policy "Creators submit only their saved draft version"
  on public.creator_game_submissions for insert to authenticated
  with check (
    creator_id = (select auth.uid())
    and status = 'pending'
    and reviewed_at is null
    and reviewer_id is null
    and exists (
      select 1
      from public.creator_game_drafts d
      where d.id = creator_game_submissions.draft_id
        and d.creator_id = (select auth.uid())
        and d.game_id = creator_game_submissions.game_id
        and d.revision = creator_game_submissions.version
        and d.title = creator_game_submissions.title
        and d.description = creator_game_submissions.description
        and d.code = creator_game_submissions.code
        and d.language = creator_game_submissions.language
    )
  );

create policy "Creators can cancel their pending submissions"
  on public.creator_game_submissions for update to authenticated
  using (
    creator_id = (select auth.uid())
    and status = 'pending'
  )
  with check (
    creator_id = (select auth.uid())
    and status = 'cancelled'
    and reviewed_at is null
    and reviewer_id is null
  );

create or replace function public.submit_creator_game(target_draft_id uuid)
returns uuid
language plpgsql
security invoker
set search_path = public, pg_temp
as $function$
declare
  new_submission_id uuid;
begin
  if (select auth.uid()) is null then
    raise insufficient_privilege using message = 'A signed-in creator is required.';
  end if;

  insert into public.creator_game_submissions
    (draft_id, creator_id, game_id, version, title, description, code, language)
  select d.id, d.creator_id, d.game_id, d.revision, d.title, d.description, d.code, d.language
  from public.creator_game_drafts d
  where d.id = target_draft_id
    and d.creator_id = (select auth.uid())
  returning id into new_submission_id;

  if new_submission_id is null then
    raise no_data_found using message = 'Draft not found or not owned by this account.';
  end if;

  return new_submission_id;
end;
$function$;

revoke all on function public.submit_creator_game(uuid) from public, anon;
grant execute on function public.submit_creator_game(uuid) to authenticated;

create or replace function public.moderate_creator_submission(
  target_submission_id uuid,
  decision text,
  review_note text default ''
)
returns text
language plpgsql
security definer
set search_path = ''
as $function$
declare
  submission public.creator_game_submissions%rowtype;
  note_text text := pg_catalog.btrim(coalesce(review_note, ''));
begin
  if (select auth.uid()) is distinct from '8a810190-e5e0-4c27-a4fc-d63df4ff7149'::uuid then
    raise insufficient_privilege using message = 'Only the designated administrator can review creator submissions.';
  end if;

  if decision not in ('approve','reject') then
    raise invalid_parameter_value using message = 'Decision must be approve or reject.';
  end if;
  if decision = 'reject' and note_text = '' then
    raise invalid_parameter_value using message = 'A rejection reason is required.';
  end if;

  select * into submission
  from public.creator_game_submissions
  where id = target_submission_id
  for update;

  if not found or submission.status <> 'pending' then
    raise no_data_found using message = 'Pending submission not found. It may have been cancelled or already reviewed.';
  end if;

  if decision = 'approve' then
    insert into public.games (id, title, image_url, description, code, published, creator_id)
    values (submission.game_id, submission.title, '', submission.description, submission.code, true, submission.creator_id)
    on conflict (id) do update
      set title = excluded.title,
          image_url = excluded.image_url,
          description = excluded.description,
          code = excluded.code,
          published = true,
          creator_id = excluded.creator_id;

    update public.creator_game_submissions
      set status = 'approved',
          reviewed_at = pg_catalog.now(),
          reviewer_id = (select auth.uid()),
          review_note = coalesce(nullif(note_text,''), 'Approved')
      where id = target_submission_id;
    return 'approved';
  end if;

  update public.creator_game_submissions
    set status = 'rejected',
        reviewed_at = pg_catalog.now(),
        reviewer_id = (select auth.uid()),
        review_note = note_text
    where id = target_submission_id;
  return 'rejected';
end;
$function$;

revoke all on function public.moderate_creator_submission(uuid, text, text) from public, anon;
grant execute on function public.moderate_creator_submission(uuid, text, text) to authenticated;