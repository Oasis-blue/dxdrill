-- DxDrill update-31: aggregated admin incident analytics.
-- Safe to run more than once. Does not alter or delete existing incident data.

create index if not exists error_reports_created_code
  on public.error_reports (created_at desc, reference_code);

create or replace function public.admin_error_analytics(p_days integer default 30)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_days integer := greatest(7, least(coalesce(p_days, 30), 90));
  v_since timestamptz;
  v_totals jsonb;
  v_trend jsonb;
  v_codes jsonb;
  v_modules jsonb;
begin
  if not exists (
    select 1 from public.profiles
    where profiles.id = auth.uid() and profiles.is_admin = true
  ) then
    raise exception 'not allowed';
  end if;

  v_since := date_trunc('day', now()) - make_interval(days => v_days - 1);

  select jsonb_build_object(
    'incidents', count(*),
    'open_incidents', count(*) filter (where status in ('open','investigating')),
    'critical_incidents', count(*) filter (where severity = 'critical'),
    'affected_users', count(distinct user_id),
    'affected_devices', count(distinct device_key)
  ) into v_totals
  from public.error_reports where created_at >= v_since;

  select coalesce(jsonb_agg(jsonb_build_object(
    'day', to_char(day_bucket, 'YYYY-MM-DD'), 'incidents', incident_count
  ) order by day_bucket), '[]'::jsonb)
  into v_trend
  from (
    select days.day_bucket, count(e.id)::integer as incident_count
    from generate_series(date_trunc('day', v_since), date_trunc('day', now()), interval '1 day') as days(day_bucket)
    left join public.error_reports e
      on e.created_at >= days.day_bucket and e.created_at < days.day_bucket + interval '1 day'
    group by days.day_bucket
  ) daily;

  select coalesce(jsonb_agg(jsonb_build_object(
    'code', code, 'incidents', incidents,
    'affected_users', affected_users, 'affected_devices', affected_devices
  ) order by incidents desc, code), '[]'::jsonb)
  into v_codes
  from (
    select reference_code as code, count(*)::integer as incidents,
      count(distinct user_id)::integer as affected_users,
      count(distinct device_key)::integer as affected_devices
    from public.error_reports where created_at >= v_since group by reference_code
  ) grouped_codes;

  select coalesce(jsonb_agg(jsonb_build_object('module', module, 'incidents', incidents)
    order by incidents desc, module), '[]'::jsonb)
  into v_modules
  from (
    select module, count(*)::integer as incidents
    from public.error_reports where created_at >= v_since group by module
  ) grouped_modules;

  return jsonb_build_object('days', v_days, 'totals', coalesce(v_totals, '{}'::jsonb),
    'trend', v_trend, 'codes', v_codes, 'modules', v_modules);
end;
$$;

revoke all on function public.admin_error_analytics(integer) from public;
grant execute on function public.admin_error_analytics(integer) to authenticated;


-- Opt-in Brevo email study reminders (appended after update-31 was already released).
-- Safe to rerun independently; email remains disabled for every account by default.
alter table public.study_reminder_preferences
  add column if not exists email_enabled boolean not null default false;

create table if not exists public.study_email_reminder_deliveries (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  local_date date not null,
  status text not null default 'queued'
    check (status in ('queued','sent','skipped','failed')),
  created_at timestamptz not null default now(),
  sent_at timestamptz,
  error_code text,
  unique (user_id, local_date)
);
create index if not exists study_email_reminder_deliveries_status
  on public.study_email_reminder_deliveries(status, created_at);
alter table public.study_email_reminder_deliveries enable row level security;
revoke all on public.study_email_reminder_deliveries from public, anon, authenticated;
grant select, insert, update, delete on public.study_email_reminder_deliveries to service_role;
grant usage, select on sequence public.study_email_reminder_deliveries_id_seq to service_role;
comment on column public.study_reminder_preferences.email_enabled is
  'Independent opt-in for a daily practice reminder email, using the saved schedule and quiet hours.';
comment on table public.study_email_reminder_deliveries is
  'Private server-managed deduplication log: one email reminder attempt per account and local calendar day.';
