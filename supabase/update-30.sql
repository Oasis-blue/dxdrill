-- DxDrill update-30: privacy-conscious error reporting and admin incident review.
-- Run once in Supabase SQL Editor. Safe to run again.

create table if not exists public.error_reports (
  id bigint generated always as identity primary key,
  reference_code text not null check (reference_code ~ '^[A-Z]+-[A-Z]+-[0-9]{3}$'),
  module text not null check (char_length(module) between 1 and 40),
  severity text not null check (severity in ('low','medium','high','critical')),
  user_message text not null check (char_length(user_message) between 1 and 240),
  description text not null default '' check (char_length(description) <= 800),
  technical_message text not null default '' check (char_length(technical_message) <= 240),
  context jsonb not null default '{}'::jsonb,
  device_hash text not null check (char_length(device_hash) between 1 and 80),
  user_id uuid references auth.users(id) on delete set null,
  status text not null default 'open' check (status in ('open','investigating','resolved','dismissed')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists error_reports_created on public.error_reports(created_at desc);
create index if not exists error_reports_status on public.error_reports(status, created_at desc);
create index if not exists error_reports_code on public.error_reports(reference_code);

alter table public.error_reports enable row level security;
revoke all on public.error_reports from anon, authenticated;
grant usage, select on sequence public.error_reports_id_seq to authenticated;

create or replace function public.submit_error_report(
  p_code text, p_module text, p_severity text, p_message text,
  p_description text default '', p_context jsonb default '{}'::jsonb, p_device text default ''
) returns jsonb language plpgsql security definer set search_path = public as $$
declare
  v_device text := left(regexp_replace(coalesce(p_device,''),'[^A-Za-z0-9_-]','','g'),80);
  v_count integer;
  v_id bigint;
begin
  if p_code !~ '^[A-Z]+-[A-Z]+-[0-9]{3}$' or p_severity not in ('low','medium','high','critical')
     or char_length(coalesce(p_message,'')) not between 1 and 240
     or char_length(coalesce(p_description,'')) > 800
     or v_device = '' then raise exception 'invalid error report'; end if;
  select count(*) into v_count from public.error_reports
    where device_hash=v_device and created_at > now() - interval '24 hours';
  if v_count >= 12 then raise exception 'report limit reached'; end if;
  insert into public.error_reports(reference_code,module,severity,user_message,description,technical_message,context,device_hash,user_id)
  values(p_code,left(coalesce(p_module,'Application'),40),p_severity,p_message,left(coalesce(p_description,''),800),
    left(coalesce(p_context->>'detail',''),240),
    jsonb_build_object('page',left(coalesce(p_context->>'page',''),32),
      'version',left(coalesce(p_context->>'version',''),32),
      'browser',left(coalesce(p_context->>'browser',''),180),
      'language',left(coalesce(p_context->>'language',''),16),
      'online',coalesce((p_context->>'online')::boolean,true)),
    v_device,auth.uid()) returning id into v_id;
  return jsonb_build_object('ok',true,'id',v_id);
end $$;
revoke all on function public.submit_error_report(text,text,text,text,text,jsonb,text) from public;
grant execute on function public.submit_error_report(text,text,text,text,text,jsonb,text) to anon, authenticated;

create or replace function public.admin_error_reports(p_status text default 'open', p_limit integer default 100)
returns table(id bigint,reference_code text,module text,severity text,user_message text,description text,
  technical_message text,context jsonb,status text,created_at timestamptz,updated_at timestamptz)
language plpgsql security definer set search_path = public as $$
begin
  if not exists(select 1 from public.profiles where profiles.id=auth.uid() and profiles.is_admin=true) then
    raise exception 'not allowed';
  end if;
  return query select e.id,e.reference_code,e.module,e.severity,e.user_message,e.description,
    e.technical_message,e.context,e.status,e.created_at,e.updated_at
  from public.error_reports e
  where (p_status='all' or e.status=p_status)
  order by case e.severity when 'critical' then 1 when 'high' then 2 when 'medium' then 3 else 4 end, e.created_at desc
  limit greatest(1,least(coalesce(p_limit,100),200));
end $$;
revoke all on function public.admin_error_reports(text,integer) from public;
grant execute on function public.admin_error_reports(text,integer) to authenticated;

create or replace function public.admin_update_error_report(p_id bigint,p_status text)
returns boolean language plpgsql security definer set search_path = public as $$
begin
  if not exists(select 1 from public.profiles where profiles.id=auth.uid() and profiles.is_admin=true) then
    raise exception 'not allowed';
  end if;
  if p_status not in ('open','investigating','resolved','dismissed') then raise exception 'invalid status'; end if;
  update public.error_reports set status=p_status,updated_at=now() where id=p_id;
  return found;
end $$;
revoke all on function public.admin_update_error_report(bigint,text) from public;
grant execute on function public.admin_update_error_report(bigint,text) to authenticated;
