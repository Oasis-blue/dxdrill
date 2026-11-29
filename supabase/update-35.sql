-- DxDrill update 35: structured learning library foundation.
-- Additive only: does not alter the live question bank, profiles, learner progress,
-- institution memberships, or legacy class assignments.
-- Run after update-34.sql. Safe to re-run.
--
-- Initial release is text-first. No Storage bucket, sample content, user backfill,
-- or automatic promotion into the live MCQ/True-False bank is created here.

create table if not exists public.library_content_editors (
  user_id uuid primary key references auth.users(id) on delete cascade,
  assigned_by uuid references auth.users(id) on delete set null,
  assigned_at timestamptz not null default now(),
  revoked_at timestamptz
);
alter table public.library_content_editors enable row level security;
revoke all on public.library_content_editors from public, anon, authenticated;

create or replace function public.is_library_editor()
returns boolean
language sql
security definer
stable
set search_path = public, auth
as $$
  select coalesce(public.is_admin(), false)
    or exists (
      select 1
      from public.library_content_editors e
      where e.user_id = auth.uid()
        and e.revoked_at is null
    )
$$;

create or replace function public.admin_set_library_content_editor(
  p_user_id uuid,
  p_enabled boolean default true
)
returns void
language plpgsql
security definer
set search_path = public, auth
as $$
begin
  if auth.uid() is null or not public.is_admin() then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if p_user_id is null or not exists (select 1 from auth.users u where u.id = p_user_id) then
    raise exception 'user not found';
  end if;

  if coalesce(p_enabled, false) then
    insert into public.library_content_editors (user_id, assigned_by, assigned_at, revoked_at)
    values (p_user_id, auth.uid(), now(), null)
    on conflict (user_id) do update
      set assigned_by = excluded.assigned_by,
          assigned_at = now(),
          revoked_at = null;
  else
    update public.library_content_editors
      set revoked_at = coalesce(revoked_at, now())
      where user_id = p_user_id;
  end if;
end
$$;

create table if not exists public.library_collections (
  id uuid primary key default gen_random_uuid(),
  source_institution_id uuid references public.institutions(id) on delete set null,
  source_institution_label text,
  collection_type text not null check (collection_type in ('mb','incourse','other_assessment','pbl')),
  title text not null check (char_length(trim(title)) between 2 and 240),
  cohort_label text,
  academic_year text,
  session_label text,
  sitting_date date,
  subject_id text,
  source_attribution text,
  source_reference text,
  provenance_notes text,
  rights_status text not null default 'pending'
    check (rights_status in ('pending','cleared','restricted','denied')),
  rights_basis text,
  rights_notes text,
  rights_reviewed_by uuid references auth.users(id) on delete set null,
  rights_reviewed_at timestamptz,
  audience_scope text not null default 'all_authenticated'
    check (audience_scope in ('all_authenticated','restricted')),
  status text not null default 'draft'
    check (status in ('draft','pending_review','published','rejected','archived')),
  created_by uuid references auth.users(id) on delete set null,
  updated_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (status <> 'published' or (
    rights_status = 'cleared'
    and audience_scope = 'all_authenticated'
    and nullif(trim(coalesce(rights_basis,'')), '') is not null
  ))
);
alter table public.library_collections
  add column if not exists source_institution_label text;

create index if not exists library_collections_catalogue
  on public.library_collections (collection_type, status, academic_year, created_at desc);
create index if not exists library_collections_origin
  on public.library_collections (source_institution_id, status);


-- Preserve a displayable institution-of-origin label on published resources.
-- Learners can read the published library across schools without receiving
-- general read access to the private institution directory.
create or replace function public.library_capture_source_institution_label()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.source_institution_id is not null then
    select i.name into new.source_institution_label
    from public.institutions i where i.id = new.source_institution_id;
    if not found then
      raise exception 'source institution not found';
    end if;
  end if;
  return new;
end
$$;
drop trigger if exists library_source_institution_label on public.library_collections;
create trigger library_source_institution_label
  before insert or update of source_institution_id on public.library_collections
  for each row execute function public.library_capture_source_institution_label();
revoke all on function public.library_capture_source_institution_label() from public, anon, authenticated;
create table if not exists public.library_items (
  id uuid primary key default gen_random_uuid(),
  collection_id uuid not null references public.library_collections(id) on delete cascade,
  sort_order integer not null default 0,
  item_format text not null default 'essay'
    check (item_format in ('essay','short_answer','mcq','true_false','mixed','case','other')),
  prompt text not null check (char_length(trim(prompt)) > 0),
  subject_id text,
  topic_id text,
  source_item_label text,
  status text not null default 'draft'
    check (status in ('draft','pending_review','published','rejected','archived')),
  created_by uuid references auth.users(id) on delete set null,
  updated_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (collection_id, sort_order)
);
create index if not exists library_items_collection_order
  on public.library_items (collection_id, sort_order);
create index if not exists library_items_subject_topic
  on public.library_items (subject_id, topic_id, status);

create table if not exists public.library_item_parts (
  id uuid primary key default gen_random_uuid(),
  item_id uuid not null references public.library_items(id) on delete cascade,
  sort_order integer not null default 0,
  part_type text not null
    check (part_type in ('pbl_stage','prompt','learning_objective','context','instruction','other')),
  heading text,
  body text not null check (char_length(trim(body)) > 0),
  reveal_order integer,
  status text not null default 'draft'
    check (status in ('draft','pending_review','published','rejected','archived')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (item_id, sort_order)
);
create index if not exists library_item_parts_order
  on public.library_item_parts (item_id, sort_order);

create table if not exists public.library_answers (
  id uuid primary key default gen_random_uuid(),
  item_id uuid not null references public.library_items(id) on delete cascade,
  answer_kind text not null
    check (answer_kind in ('proposed_model','official_key','facilitator_notes')),
  body text not null check (char_length(trim(body)) > 0),
  source_attribution text,
  author_label text,
  status text not null default 'draft'
    check (status in ('draft','pending_review','published','rejected','archived')),
  created_by uuid references auth.users(id) on delete set null,
  updated_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists library_answers_item
  on public.library_answers (item_id, answer_kind, status);


create or replace function public.library_guard_answer_metadata()
returns trigger
language plpgsql
set search_path = public, auth
as $$
begin
  if tg_op = 'INSERT' then
    new.created_by := auth.uid();
  else
    new.created_by := old.created_by;
  end if;
  new.updated_by := auth.uid();
  new.updated_at := now();
  return new;
end
$$;
drop trigger if exists library_answer_metadata_guard on public.library_answers;
create trigger library_answer_metadata_guard
  before insert or update on public.library_answers
  for each row execute function public.library_guard_answer_metadata();
create table if not exists public.library_rubric_criteria (
  id uuid primary key default gen_random_uuid(),
  item_id uuid not null references public.library_items(id) on delete cascade,
  sort_order integer not null default 0,
  criterion text not null check (char_length(trim(criterion)) > 0),
  descriptor text,
  marks numeric(8,2) check (marks is null or marks >= 0),
  status text not null default 'draft'
    check (status in ('draft','pending_review','published','rejected','archived')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (item_id, sort_order)
);
create index if not exists library_rubric_item
  on public.library_rubric_criteria (item_id, sort_order);


create or replace function public.library_touch_updated_at()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  new.updated_at := now();
  return new;
end
$$;
drop trigger if exists library_item_part_touch on public.library_item_parts;
create trigger library_item_part_touch before update on public.library_item_parts
  for each row execute function public.library_touch_updated_at();
drop trigger if exists library_answer_touch on public.library_answers;
create trigger library_answer_touch before update on public.library_answers
  for each row execute function public.library_touch_updated_at();
drop trigger if exists library_rubric_touch on public.library_rubric_criteria;
create trigger library_rubric_touch before update on public.library_rubric_criteria
  for each row execute function public.library_touch_updated_at();
create table if not exists public.library_derivatives (
  id uuid primary key default gen_random_uuid(),
  source_item_id uuid not null references public.library_items(id) on delete cascade,
  derivative_format text not null
    check (derivative_format in ('mcq','true_false','short_answer','other')),
  content jsonb not null check (jsonb_typeof(content) = 'object'),
  generation_method text,
  provenance_notes text,
  review_status text not null default 'draft'
    check (review_status in ('draft','pending_review','approved','rejected','archived')),
  created_by uuid references auth.users(id) on delete set null,
  reviewed_by uuid references auth.users(id) on delete set null,
  reviewed_at timestamptz,
  approved_live_question_id text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists library_derivatives_source
  on public.library_derivatives (source_item_id, review_status);

-- Keep creator/reviewer and rights-review metadata trustworthy even when editors
-- have direct row-level authoring access.
create or replace function public.library_guard_collection_metadata()
returns trigger
language plpgsql
set search_path = public, auth
as $$
begin
  if tg_op = 'INSERT' then
    new.created_by := auth.uid();
    new.updated_by := auth.uid();
    if not public.is_admin() and new.rights_status <> 'pending' then
      raise exception 'only platform admins may set rights status' using errcode = '42501';
    end if;
    if new.rights_status = 'cleared'
       and nullif(trim(coalesce(new.rights_basis,'')), '') is null then
      raise exception 'rights basis is required before clearance';
    end if;
    if new.rights_status <> 'pending' then
      new.rights_reviewed_by := auth.uid();
      new.rights_reviewed_at := now();
    else
      new.rights_reviewed_by := null;
      new.rights_reviewed_at := null;
    end if;
    return new;
  end if;

  new.updated_by := auth.uid();
  new.updated_at := now();
  new.created_by := old.created_by;
  if new.rights_status is distinct from old.rights_status then
    if not public.is_admin() then
      raise exception 'only platform admins may change rights status' using errcode = '42501';
    end if;
    if new.rights_status = 'cleared'
       and nullif(trim(coalesce(new.rights_basis,'')), '') is null then
      raise exception 'rights basis is required before clearance';
    end if;
    new.rights_reviewed_by := auth.uid();
    new.rights_reviewed_at := now();
    if new.rights_status <> 'cleared' and new.status = 'published' then
      new.status := 'draft';
    end if;
  else
    new.rights_reviewed_by := old.rights_reviewed_by;
    new.rights_reviewed_at := old.rights_reviewed_at;
    if old.rights_status = 'cleared' and not public.is_admin()
       and (new.rights_basis is distinct from old.rights_basis
         or new.rights_notes is distinct from old.rights_notes) then
      raise exception 'only platform admins may alter cleared rights evidence' using errcode = '42501';
    end if;
  end if;
  return new;
end
$$;
drop trigger if exists library_collection_metadata_guard on public.library_collections;
create trigger library_collection_metadata_guard
  before insert or update on public.library_collections
  for each row execute function public.library_guard_collection_metadata();

create or replace function public.library_guard_item_metadata()
returns trigger
language plpgsql
set search_path = public, auth
as $$
begin
  if tg_op = 'INSERT' then
    new.created_by := auth.uid();
  else
    new.created_by := old.created_by;
  end if;
  new.updated_by := auth.uid();
  new.updated_at := now();
  return new;
end
$$;
drop trigger if exists library_item_metadata_guard on public.library_items;
create trigger library_item_metadata_guard
  before insert or update on public.library_items
  for each row execute function public.library_guard_item_metadata();

create or replace function public.library_guard_derivative_review()
returns trigger
language plpgsql
set search_path = public, auth
as $$
begin
  if tg_op = 'INSERT' then
    new.created_by := auth.uid();
    new.reviewed_by := null;
    new.reviewed_at := null;
    new.approved_live_question_id := null;
    if new.review_status = 'approved' then
      raise exception 'a derivative must be reviewed after creation';
    end if;
    return new;
  end if;

  new.created_by := old.created_by;
  if old.approved_live_question_id is not null
     and (new.content is distinct from old.content
       or new.derivative_format is distinct from old.derivative_format)
     and not public.is_admin() then
    raise exception 'a derivative linked to the live bank cannot be edited' using errcode = '42501';
  end if;
  if old.review_status = 'approved'
     and (new.content is distinct from old.content
       or new.derivative_format is distinct from old.derivative_format
       or new.generation_method is distinct from old.generation_method
       or new.provenance_notes is distinct from old.provenance_notes)
     and new.review_status = old.review_status then
    new.review_status := 'pending_review';
  end if;
  if new.review_status is distinct from old.review_status then
    if new.review_status = 'approved' then
      if not public.is_library_editor() then
        raise exception 'not allowed' using errcode = '42501';
      end if;
      if auth.uid() = old.created_by and not public.is_admin() then
        raise exception 'authors cannot approve their own derivatives' using errcode = '42501';
      end if;
      new.reviewed_by := auth.uid();
      new.reviewed_at := now();
    else
      new.reviewed_by := null;
      new.reviewed_at := null;
    end if;
  else
    new.reviewed_by := old.reviewed_by;
    new.reviewed_at := old.reviewed_at;
  end if;

  if new.approved_live_question_id is distinct from old.approved_live_question_id
     and not public.is_admin() then
    raise exception 'only platform admins may link a derivative to the live question bank' using errcode = '42501';
  end if;
  if new.approved_live_question_id is not null and new.review_status <> 'approved' then
    raise exception 'only approved derivatives may be linked to a live question';
  end if;
  new.updated_at := now();
  return new;
end
$$;
drop trigger if exists library_derivative_review_guard on public.library_derivatives;
create trigger library_derivative_review_guard
  before insert or update on public.library_derivatives
  for each row execute function public.library_guard_derivative_review();

create or replace function public.library_collection_is_visible(p_collection_id uuid)
returns boolean
language sql
security definer
stable
set search_path = public
as $$
  select exists (
    select 1 from public.library_collections c
    where c.id = p_collection_id
      and c.status = 'published'
      and c.rights_status = 'cleared'
      and c.audience_scope = 'all_authenticated'
  )
$$;

create or replace function public.library_item_is_visible(p_item_id uuid)
returns boolean
language sql
security definer
stable
set search_path = public
as $$
  select exists (
    select 1
    from public.library_items i
    join public.library_collections c on c.id = i.collection_id
    where i.id = p_item_id
      and i.status = 'published'
      and c.status = 'published'
      and c.rights_status = 'cleared'
      and c.audience_scope = 'all_authenticated'
  )
$$;

alter table public.library_collections enable row level security;
alter table public.library_items enable row level security;
alter table public.library_item_parts enable row level security;
alter table public.library_answers enable row level security;
alter table public.library_rubric_criteria enable row level security;
alter table public.library_derivatives enable row level security;

revoke all on public.library_collections, public.library_items,
  public.library_item_parts, public.library_answers,
  public.library_rubric_criteria, public.library_derivatives
from anon, authenticated;

grant select, insert, update, delete on public.library_collections,
  public.library_items, public.library_item_parts, public.library_answers,
  public.library_rubric_criteria, public.library_derivatives to authenticated;

-- Collections: learners see only published, cross-institution, rights-cleared rows.
drop policy if exists library_collections_read on public.library_collections;
create policy library_collections_read on public.library_collections
  for select to authenticated
  using (
    (status = 'published' and rights_status = 'cleared'
      and audience_scope = 'all_authenticated')
    or public.is_library_editor()
  );
drop policy if exists library_collections_insert on public.library_collections;
create policy library_collections_insert on public.library_collections
  for insert to authenticated
  with check (public.is_library_editor() and status = 'draft'
    and rights_status = 'pending');
drop policy if exists library_collections_update on public.library_collections;
create policy library_collections_update on public.library_collections
  for update to authenticated
  using (public.is_library_editor())
  with check (public.is_library_editor()
    and (status <> 'published' or (rights_status = 'cleared'
      and audience_scope = 'all_authenticated'
      and nullif(trim(coalesce(rights_basis,'')), '') is not null)));
drop policy if exists library_collections_delete on public.library_collections;
create policy library_collections_delete on public.library_collections
  for delete to authenticated
  using (public.is_library_editor() and status <> 'published');

-- Source items can be published only inside an already-published collection.
drop policy if exists library_items_read on public.library_items;
create policy library_items_read on public.library_items
  for select to authenticated
  using (public.library_item_is_visible(id) or public.is_library_editor());
drop policy if exists library_items_insert on public.library_items;
create policy library_items_insert on public.library_items
  for insert to authenticated
  with check (public.is_library_editor() and status = 'draft'
    and exists (select 1 from public.library_collections c
      where c.id = collection_id and c.status <> 'archived'));
drop policy if exists library_items_update on public.library_items;
create policy library_items_update on public.library_items
  for update to authenticated
  using (public.is_library_editor())
  with check (public.is_library_editor()
    and (status <> 'published' or public.library_collection_is_visible(collection_id)));
drop policy if exists library_items_delete on public.library_items;
create policy library_items_delete on public.library_items
  for delete to authenticated
  using (public.is_library_editor() and status <> 'published');

-- Child content inherits visibility from its source item. Editors retain access
-- to unpublished material for authoring and moderation.
drop policy if exists library_item_parts_read on public.library_item_parts;
create policy library_item_parts_read on public.library_item_parts
  for select to authenticated
  using ((status = 'published' and public.library_item_is_visible(item_id))
    or public.is_library_editor());
drop policy if exists library_item_parts_write on public.library_item_parts;
create policy library_item_parts_write on public.library_item_parts
  for all to authenticated
  using (public.is_library_editor())
  with check (public.is_library_editor());

drop policy if exists library_answers_read on public.library_answers;
create policy library_answers_read on public.library_answers
  for select to authenticated
  using ((status = 'published' and public.library_item_is_visible(item_id))
    or public.is_library_editor());
drop policy if exists library_answers_write on public.library_answers;
create policy library_answers_write on public.library_answers
  for all to authenticated
  using (public.is_library_editor())
  with check (public.is_library_editor());

drop policy if exists library_rubric_read on public.library_rubric_criteria;
create policy library_rubric_read on public.library_rubric_criteria
  for select to authenticated
  using ((status = 'published' and public.library_item_is_visible(item_id))
    or public.is_library_editor());
drop policy if exists library_rubric_write on public.library_rubric_criteria;
create policy library_rubric_write on public.library_rubric_criteria
  for all to authenticated
  using (public.is_library_editor())
  with check (public.is_library_editor());

drop policy if exists library_derivatives_read on public.library_derivatives;
create policy library_derivatives_read on public.library_derivatives
  for select to authenticated
  using ((review_status = 'approved' and public.library_item_is_visible(source_item_id))
    or public.is_library_editor());
drop policy if exists library_derivatives_insert on public.library_derivatives;
create policy library_derivatives_insert on public.library_derivatives
  for insert to authenticated
  with check (public.is_library_editor() and review_status in ('draft','pending_review'));
drop policy if exists library_derivatives_update on public.library_derivatives;
create policy library_derivatives_update on public.library_derivatives
  for update to authenticated
  using (public.is_library_editor())
  with check (public.is_library_editor());
drop policy if exists library_derivatives_delete on public.library_derivatives;
create policy library_derivatives_delete on public.library_derivatives
  for delete to authenticated
  using (public.is_library_editor() and review_status <> 'approved'
    and approved_live_question_id is null);

revoke all on function public.is_library_editor(),
  public.admin_set_library_content_editor(uuid,boolean),
  public.library_collection_is_visible(uuid),
  public.library_item_is_visible(uuid)
from public, anon;
grant execute on function public.is_library_editor(),
  public.library_collection_is_visible(uuid),
  public.library_item_is_visible(uuid)
to authenticated;
grant execute on function public.admin_set_library_content_editor(uuid,boolean)
to authenticated;

comment on table public.library_collections is
  'Structured source collections. Past Questions comprises MB, incourse and other_assessment; PBL is separate.';
comment on table public.library_items is
  'Canonical source questions/cases. Original wording remains separate from practice derivatives.';
comment on table public.library_derivatives is
  'Reviewed practice derivatives linked to source items; approval does not automatically insert them into the live question bank.';
comment on table public.library_content_editors is
  'Platform-wide content-editor assignments. Only platform admins may assign or revoke editors.';

-- Existing profiles, profiles.class_id, question IDs, answers, TF attempts,
-- scoring, streaks, analytics, leaderboards and institution memberships are untouched.
