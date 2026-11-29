-- DxDrill update 33: platform-admin institution controls.
-- Run once in Supabase SQL Editor. Safe to run again.

create table if not exists public.platform_feature_flags (
  key text primary key check (key ~ '^[a-z0-9_]{2,80}$'),
  enabled boolean not null default false,
  updated_by uuid references auth.users(id) on delete set null,
  updated_at timestamptz not null default now()
);
alter table public.platform_feature_flags enable row level security;
revoke all on public.platform_feature_flags from anon, authenticated;
insert into public.platform_feature_flags (key, enabled)
values ('institutions_ui_enabled', false)
on conflict (key) do nothing;

create or replace function public.institution_feature_enabled()
returns boolean
language sql security definer stable set search_path = public as $feature$
  select coalesce((select f.enabled from public.platform_feature_flags f
    where f.key = 'institutions_ui_enabled'), false)
$feature$;

create or replace function public.platform_institution_admin_data()
returns jsonb
language plpgsql security definer stable set search_path = public, auth as $$
declare result jsonb;
begin
  if auth.uid() is null or not public.is_admin() then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  select jsonb_build_object(
    'enabled', coalesce((select f.enabled from public.platform_feature_flags f
      where f.key = 'institutions_ui_enabled'), false),
    'institutions', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', i.id, 'name', i.name, 'slug', i.slug, 'status', i.status,
        'directory_visible', coalesce(i.settings->'directory_visible' = 'true'::jsonb, false),
        'open_registration', coalesce(i.settings->'open_registration' = 'true'::jsonb, false)
      ) order by i.name)
      from public.institutions i
    ), '[]'::jsonb)
  ) into result;
  return result;
end
$$;

create or replace function public.admin_set_institutions_enabled(p_enabled boolean)
returns boolean
language plpgsql security definer set search_path = public, auth as $$
begin
  if auth.uid() is null or not public.is_admin() then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  insert into public.platform_feature_flags(key, enabled, updated_by, updated_at)
  values ('institutions_ui_enabled', coalesce(p_enabled, false), auth.uid(), now())
  on conflict (key) do update
    set enabled = excluded.enabled, updated_by = excluded.updated_by, updated_at = now();
  return coalesce(p_enabled, false);
end
$$;

create or replace function public.admin_update_institution_name(
  p_institution_id uuid, p_name text
)
returns void
language plpgsql security definer set search_path = public, auth as $$
declare v_name text := trim(coalesce(p_name, ''));
begin
  if auth.uid() is null or not public.is_admin() then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if char_length(v_name) not between 2 and 120 then
    raise exception 'institution name must be between 2 and 120 characters';
  end if;
  update public.institutions
    set name = v_name, updated_at = now()
    where id = p_institution_id;
  if not found then raise exception 'institution not found'; end if;
end
$$;

revoke all on function public.institution_feature_enabled(),
  public.platform_institution_admin_data(),
  public.admin_set_institutions_enabled(boolean),
  public.admin_update_institution_name(uuid,text)
from public, anon;
grant execute on function public.institution_feature_enabled() to authenticated;
grant execute on function public.platform_institution_admin_data(),
  public.admin_set_institutions_enabled(boolean),
  public.admin_update_institution_name(uuid,text)
to authenticated;
