-- DxDrill update-44: one-time 9:00 AM daily email reminder rollout for existing testers.
-- Run once in Supabase SQL Editor AFTER update-31 and update-43.
-- This affects accounts that exist at execution time only; future signups remain opted out.
-- It does not send an email. The separate rollout announcement is sent only after verification.

do $$
declare
  affected integer := 0;
begin
  insert into public.study_reminder_preferences (
    user_id, enabled, local_time, timezone, days_of_week,
    quiet_start, quiet_end, email_enabled, reminder_type
  )
  select
    u.id, true, '09:00'::time, 'Africa/Lagos', array[1,2,3,4,5,6,7]::smallint[],
    null, null, true, 'daily_practice'
  from auth.users u
  where u.deleted_at is null
    and u.email is not null
  on conflict (user_id) do update set
    enabled = true,
    local_time = '09:00'::time,
    timezone = 'Africa/Lagos',
    days_of_week = array[1,2,3,4,5,6,7]::smallint[],
    email_enabled = true,
    reminder_type = 'daily_practice';

  get diagnostics affected = row_count;
  raise notice 'Daily email reminders enabled for % existing accounts at 09:00 Africa/Lagos. Future signups are unchanged.', affected;
end $$;
