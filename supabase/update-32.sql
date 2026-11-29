-- DxDrill update-32: additive institution foundation.
-- Run in Supabase SQL Editor after the existing setup/update scripts.
-- This migration deliberately does NOT assign existing users to institutions,
-- change profiles.class_id, alter the shared curriculum, or activate onboarding.
-- Safe to re-run: tables/indexes/policies/functions are created or replaced.
--
-- Rollback: do not drop these tables after institutions/invitations/memberships
-- have been created. A safe rollback requires exporting those records first and
-- confirming that update-33/application code does not depend on this schema.

create schema if not exists extensions;
create extension if not exists pgcrypto with schema extensions;

create table if not exists public.institutions (
  id uuid primary key default gen_random_uuid(),
  name text not null check (char_length(trim(name)) between 2 and 120),
  slug text not null unique check (slug ~ '^[a-z0-9][a-z0-9-]{1,58}[a-z0-9]$'),
  status text not null default 'active' check (status in ('active','suspended')),
  settings jsonb not null default '{}'::jsonb check (jsonb_typeof(settings) = 'object'),
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- A person may belong to more than one institution. This is separate from the
-- legacy profiles.class_id field and does not alter current class assignments.
create table if not exists public.institution_memberships (
  id bigint generated always as identity primary key,
  institution_id uuid not null references public.institutions(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null default 'student' check (role in ('student','admin')),
  status text not null default 'active' check (status in ('active','suspended')),
  joined_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  unique (institution_id, user_id)
);
create index if not exists institution_memberships_user
  on public.institution_memberships (user_id, status, institution_id);
create index if not exists institution_memberships_institution
  on public.institution_memberships (institution_id, status, role);

-- Cohorts owned by an institution; kept distinct from the existing shared
-- U20-U26 classes until the application integration phase.
create table if not exists public.institution_classes (
  id uuid primary key default gen_random_uuid(),
  institution_id uuid not null references public.institutions(id) on delete cascade,
  name text not null check (char_length(trim(name)) between 1 and 80),
  level text not null default '' check (char_length(level) <= 40),
  created_at timestamptz not null default now(),
  unique (institution_id, name)
);
create index if not exists institution_classes_institution
  on public.institution_classes (institution_id);

-- Only a SHA-256 hash is stored. The raw invite code is returned once by the
-- creation RPC and is never readable from the table.
create table if not exists public.institution_invites (
  id uuid primary key default gen_random_uuid(),
  institution_id uuid not null references public.institutions(id) on delete cascade,
  code_hash bytea not null unique,
  role text not null default 'student' check (role in ('student','admin')),
  created_by uuid references auth.users(id) on delete set null,
  expires_at timestamptz not null,
  max_uses integer not null default 1 check (max_uses between 1 and 500),
  uses_count integer not null default 0 check (uses_count >= 0),
  revoked_at timestamptz,
  created_at timestamptz not null default now()
);
create index if not exists institution_invites_institution
  on public.institution_invites (institution_id, created_at desc);

create or replace function public.institution_is_admin(p_institution_id uuid)
returns boolean
language sql security definer stable set search_path = public, auth as $$
  select coalesce(public.is_admin(), false)
    or exists (
      select 1 from public.institution_memberships m
      where m.institution_id = p_institution_id
        and m.user_id = auth.uid()
        and m.role = 'admin'
        and m.status = 'active'
    )
$$;

create or replace function public.institution_is_member(p_institution_id uuid)
returns boolean
language sql security definer stable set search_path = public, auth as $$
  select coalesce(public.is_admin(), false)
    or exists (
      select 1 from public.institution_memberships m
      where m.institution_id = p_institution_id
        and m.user_id = auth.uid()
        and m.status = 'active'
    )
$$;

alter table public.institutions enable row level security;
alter table public.institution_memberships enable row level security;
alter table public.institution_classes enable row level security;
alter table public.institution_invites enable row level security;

drop policy if exists institutions_read_member on public.institutions;
create policy institutions_read_member on public.institutions
  for select to authenticated
  using (public.institution_is_member(id));

drop policy if exists institution_memberships_read_scoped on public.institution_memberships;
create policy institution_memberships_read_scoped on public.institution_memberships
  for select to authenticated
  using (user_id = auth.uid() or public.institution_is_admin(institution_id));

drop policy if exists institution_classes_read_member on public.institution_classes;
create policy institution_classes_read_member on public.institution_classes
  for select to authenticated
  using (public.institution_is_member(institution_id));

-- No direct client writes to privileged tables. All mutations go through the
-- authorization-checked RPCs below.
revoke all on public.institutions, public.institution_memberships,
  public.institution_classes, public.institution_invites from anon, authenticated;
grant select on public.institutions, public.institution_memberships,
  public.institution_classes to authenticated;

create or replace function public.admin_create_institution(
  p_name text, p_slug text, p_settings jsonb default '{}'::jsonb
)
returns uuid
language plpgsql security definer set search_path = public, auth as $$
declare v_id uuid;
begin
  if auth.uid() is null or not public.is_admin() then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if p_settings is not null and jsonb_typeof(p_settings) <> 'object' then
    raise exception 'settings must be a JSON object';
  end if;
  insert into public.institutions (name, slug, settings, created_by)
  values (trim(p_name), lower(trim(p_slug)), coalesce(p_settings, '{}'::jsonb), auth.uid())
  returning id into v_id;
  return v_id;
end
$$;

create or replace function public.admin_set_institution_admin(
  p_institution_id uuid, p_user_id uuid, p_make_admin boolean default true
)
returns void
language plpgsql security definer set search_path = public, auth as $$
begin
  -- Only a platform administrator may appoint or remove institution admins.
  if auth.uid() is null or not public.is_admin() then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if not exists (select 1 from public.institutions i
    where i.id = p_institution_id and i.status = 'active') then
    raise exception 'institution not found or inactive';
  end if;
  if not exists (select 1 from auth.users u where u.id = p_user_id) then
    raise exception 'user not found';
  end if;
  insert into public.institution_memberships (institution_id, user_id, role, status)
  values (p_institution_id, p_user_id, case when p_make_admin then 'admin' else 'student' end, 'active')
  on conflict (institution_id, user_id) do update
    set role = excluded.role, status = 'active';
end
$$;

create or replace function public.admin_create_institution_invite(
  p_institution_id uuid,
  p_role text default 'student',
  p_expires_days integer default 7,
  p_max_uses integer default 1
)
returns text
language plpgsql security definer set search_path = public, auth, extensions as $$
declare
  v_code text;
  v_role text := coalesce(nullif(trim(p_role), ''), 'student');
begin
  if auth.uid() is null then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if v_role not in ('student','admin') then raise exception 'invalid invite role'; end if;
  if not exists (select 1 from public.institutions i
    where i.id = p_institution_id and i.status = 'active') then
    raise exception 'institution not found or inactive';
  end if;
  if not public.is_admin() then
    if not public.institution_is_admin(p_institution_id) then
      raise exception 'not allowed' using errcode = '42501';
    end if;
    if v_role <> 'student' then
      raise exception 'institution administrators can only invite students' using errcode = '42501';
    end if;
  end if;
  v_code := upper(substr(encode(extensions.gen_random_bytes(24), 'hex'), 1, 24));
  insert into public.institution_invites
    (institution_id, code_hash, role, created_by, expires_at, max_uses)
  values (
    p_institution_id,
    extensions.digest(convert_to(v_code, 'UTF8'), 'sha256'),
    v_role,
    auth.uid(),
    now() + make_interval(days => least(greatest(coalesce(p_expires_days, 7), 1), 90)),
    least(greatest(coalesce(p_max_uses, 1), 1), 500)
  );
  return v_code;
end
$$;

create or replace function public.redeem_institution_invite(p_code text)
returns uuid
language plpgsql security definer set search_path = public, auth, extensions as $$
declare
  v_invite public.institution_invites%rowtype;
  v_institution_status text;
begin
  if auth.uid() is null then
    raise exception 'sign in required' using errcode = '42501';
  end if;
  if p_code is null or length(trim(p_code)) <> 24 then
    raise exception 'invalid or expired invitation';
  end if;
  select * into v_invite
  from public.institution_invites i
  where i.code_hash = extensions.digest(convert_to(upper(trim(p_code)), 'UTF8'), 'sha256')
  for update;
  if not found or v_invite.revoked_at is not null
     or v_invite.expires_at <= now() or v_invite.uses_count >= v_invite.max_uses then
    raise exception 'invalid or expired invitation';
  end if;
  select i.status into v_institution_status
  from public.institutions i where i.id = v_invite.institution_id;
  if v_institution_status is distinct from 'active' then
    raise exception 'institution is not active';
  end if;
  insert into public.institution_memberships (institution_id, user_id, role, status)
  values (v_invite.institution_id, auth.uid(), v_invite.role, 'active')
  on conflict (institution_id, user_id) do nothing;
  if not found then
    raise exception 'already a member of this institution';
  end if;
  update public.institution_invites
    set uses_count = uses_count + 1
    where id = v_invite.id;
  return v_invite.institution_id;
end
$$;

-- Public directory metadata is intentionally opt-in per institution.
create or replace function public.institution_directory()
returns table (id uuid, name text, slug text, open_registration boolean)
language sql security definer stable set search_path = public, auth as $institution$
  select i.id, i.name, i.slug,
    coalesce((i.settings->>'open_registration')::boolean, false) as open_registration
  from public.institutions i
  where i.status = 'active'
    and coalesce((i.settings->>'directory_visible')::boolean, false) = true
  order by i.name;
$institution$;

create or replace function public.my_institution_memberships()
returns table (institution_id uuid, institution_name text, institution_slug text, role text, joined_at timestamptz)
language sql security definer stable set search_path = public, auth as $institution$
  select m.institution_id, i.name, i.slug, m.role, m.joined_at
  from public.institution_memberships m
  join public.institutions i on i.id = m.institution_id
  where m.user_id = auth.uid() and m.status = 'active' and i.status = 'active'
  order by i.name;
$institution$;

create or replace function public.join_open_institution(p_institution_id uuid)
returns uuid
language plpgsql security definer set search_path = public, auth as $institution$
begin
  if auth.uid() is null then raise exception 'sign in required' using errcode = '42501'; end if;
  if not exists (
    select 1 from public.institutions i
    where i.id = p_institution_id and i.status = 'active'
      and coalesce((i.settings->>'directory_visible')::boolean, false) = true
      and coalesce((i.settings->>'open_registration')::boolean, false) = true
  ) then raise exception 'institution is not accepting open registrations'; end if;
  insert into public.institution_memberships (institution_id, user_id, role, status)
  values (p_institution_id, auth.uid(), 'student', 'active')
  on conflict (institution_id, user_id) do nothing;
  if not found then raise exception 'already a member of this institution'; end if;
  return p_institution_id;
end
$institution$;

create or replace function public.institution_admin_members(p_institution_id uuid)
returns table (
  user_id uuid, display_name text, role text, status text, joined_at timestamptz
)
language plpgsql security definer stable set search_path = public, auth as $$
begin
  if auth.uid() is null or not public.institution_is_admin(p_institution_id) then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  return query
    select m.user_id, p.display_name, m.role, m.status, m.joined_at
    from public.institution_memberships m
    join public.profiles p on p.id = m.user_id
    where m.institution_id = p_institution_id
    order by m.joined_at desc;
end
$$;

revoke all on function public.institution_is_admin(uuid),
  public.institution_is_member(uuid),
  public.admin_create_institution(text, text, jsonb),
  public.admin_set_institution_admin(uuid, uuid, boolean),
  public.admin_create_institution_invite(uuid, text, integer, integer),
  public.redeem_institution_invite(text),
  public.institution_admin_members(uuid),
  public.institution_directory(),
  public.my_institution_memberships(),
  public.join_open_institution(uuid)
from public, anon;

grant execute on function public.institution_is_admin(uuid),
  public.institution_is_member(uuid),
  public.admin_create_institution(text, text, jsonb),
  public.admin_set_institution_admin(uuid, uuid, boolean),
  public.admin_create_institution_invite(uuid, text, integer, integer),
  public.redeem_institution_invite(text),
  public.institution_admin_members(uuid),
  public.institution_directory(),
  public.my_institution_memberships(),
  public.join_open_institution(uuid)
to authenticated;

-- Existing profiles, class assignments, scores, answer history, streaks,
-- competitions, polls, and shared learning content are intentionally untouched.
