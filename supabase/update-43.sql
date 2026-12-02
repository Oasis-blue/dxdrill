-- DxDrill update-43: independent Daily Challenge email reminders.
-- Run after update-42.sql. This migration is additive and safe to rerun.
alter table public.study_reminder_preferences add column if not exists competition_email_enabled boolean not null default false;
create table if not exists public.competition_email_reminder_deliveries (
 id bigint generated always as identity primary key,
 user_id uuid not null references auth.users(id) on delete cascade,
 competition_id bigint not null references public.competitions(id) on delete cascade,
 reminder_type text not null check (reminder_type in ('competition_opening','competition_closing')),
 status text not null default 'queued' check (status in ('queued','sent','skipped','failed')),
 created_at timestamptz not null default now(), sent_at timestamptz, error_code text,
 unique (user_id, competition_id, reminder_type)
);
create index if not exists competition_email_reminder_deliveries_status on public.competition_email_reminder_deliveries(status, created_at);
alter table public.competition_email_reminder_deliveries enable row level security;
revoke all on public.competition_email_reminder_deliveries from public, anon, authenticated;
grant select, insert, update, delete on public.competition_email_reminder_deliveries to service_role;
grant usage, select on sequence public.competition_email_reminder_deliveries_id_seq to service_role;
comment on column public.study_reminder_preferences.competition_email_enabled is 'Independent opt-in for Daily Challenge opening and unfinished closing email reminders.';
