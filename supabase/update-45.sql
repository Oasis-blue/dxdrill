-- DxDrill update-45: idempotency ledger for the one-time tester announcement.
-- Run once in Supabase SQL Editor before deploying tester-announcement.
create table if not exists public.tester_announcement_deliveries (
  id bigint generated always as identity primary key,
  campaign_id text not null,
  email text not null,
  user_id uuid not null,
  status text not null default 'queued' check (status in ('queued','sent','failed')),
  error_code text,
  created_at timestamptz not null default now(),
  sent_at timestamptz,
  unique (campaign_id, email)
);
alter table public.tester_announcement_deliveries enable row level security;
revoke all on public.tester_announcement_deliveries from anon, authenticated;
