-- DxDrill update-46: private latest meaningful study activity for adaptive reminders.
-- Run once in Supabase SQL Editor before deploying the updated study-reminders function.

create or replace function public.reminder_latest_study_activity()
returns table (user_id uuid, last_activity_at timestamptz)
language sql
security definer
stable
set search_path = public, pg_temp
as $$
  select activity.user_id, max(activity.created_at) as last_activity_at
  from (
    select a.user_id, a.created_at
    from public.answers a
    where a.created_at >= now() - interval '90 days'
    union all
    select t.user_id, t.created_at
    from public.tf_attempts t
    where t.created_at >= now() - interval '90 days'
  ) activity
  group by activity.user_id;
$$;

revoke all on function public.reminder_latest_study_activity() from public, anon, authenticated;
grant execute on function public.reminder_latest_study_activity() to service_role;

comment on function public.reminder_latest_study_activity() is
  'Service-role-only latest completed MCQ/T-F activity aggregate for adaptive study reminders.';
