-- DxDrill Phase 8 Run 3: private study groups and shared weekly goals.
-- Run once in Supabase SQL Editor. Safe to run again.

create table if not exists public.study_groups (
  id uuid primary key default gen_random_uuid(),
  name text not null check (char_length(name) between 3 and 50),
  description text not null default '' check (char_length(description) <= 240),
  invite_code text not null unique check (invite_code ~ '^[A-Z0-9]{8}$'),
  created_by uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);

create table if not exists public.study_group_members (
  group_id uuid not null references public.study_groups(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null default 'member' check (role in ('owner','member')),
  joined_at timestamptz not null default now(),
  primary key (group_id, user_id)
);

create table if not exists public.study_group_goals (
  group_id uuid primary key references public.study_groups(id) on delete cascade,
  topic_id text not null check (char_length(topic_id) between 1 and 160),
  question_ids text[] not null check (cardinality(question_ids) between 1 and 2000),
  target_correct integer not null check (target_correct between 1 and 10000),
  updated_by uuid not null references auth.users(id),
  updated_at timestamptz not null default now()
);

create index if not exists study_group_members_user on public.study_group_members(user_id, joined_at);
create index if not exists study_group_answers_time on public.answers(user_id, created_at) where correct;

alter table public.study_groups enable row level security;
alter table public.study_group_members enable row level security;
alter table public.study_group_goals enable row level security;

-- A SECURITY DEFINER membership check avoids recursive RLS policies on the membership table.
create or replace function public.is_study_group_member(p_group_id uuid)
returns boolean language sql security definer stable set search_path = public as $$
  select auth.uid() is not null and exists (
    select 1 from public.study_group_members m where m.group_id=p_group_id and m.user_id=auth.uid()
  )
$$;
revoke all on function public.is_study_group_member(uuid) from public,anon;
grant execute on function public.is_study_group_member(uuid) to authenticated;

drop policy if exists study_groups_member_read on public.study_groups;
create policy study_groups_member_read on public.study_groups for select to authenticated
  using (public.is_study_group_member(id));
drop policy if exists study_group_members_peer_read on public.study_group_members;
create policy study_group_members_peer_read on public.study_group_members for select to authenticated
  using (public.is_study_group_member(study_group_members.group_id));
drop policy if exists study_group_goals_member_read on public.study_group_goals;
create policy study_group_goals_member_read on public.study_group_goals for select to authenticated
  using (public.is_study_group_member(study_group_goals.group_id));

revoke all on public.study_groups, public.study_group_members, public.study_group_goals from anon, authenticated;
grant select on public.study_groups, public.study_group_members, public.study_group_goals to authenticated;

create or replace function public.create_study_group(p_name text, p_description text default '')
returns uuid language plpgsql security definer set search_path = public as $$
declare gid uuid; code text; nm text := trim(coalesce(p_name,'')); descr text := trim(coalesce(p_description,''));
begin
  if auth.uid() is null then raise exception 'not signed in'; end if;
  if char_length(nm) not between 3 and 50 or char_length(descr) > 240 then raise exception 'check the group name and description'; end if;
  loop
    code := upper(substr(md5(random()::text || clock_timestamp()::text),1,8));
    exit when not exists (select 1 from public.study_groups where invite_code = code);
  end loop;
  insert into public.study_groups(name,description,invite_code,created_by)
    values(nm,descr,code,auth.uid()) returning id into gid;
  insert into public.study_group_members(group_id,user_id,role) values(gid,auth.uid(),'owner');
  return gid;
end $$;

create or replace function public.join_study_group(p_code text)
returns uuid language plpgsql security definer set search_path = public as $$
declare gid uuid; code text := upper(regexp_replace(coalesce(p_code,''),'[^A-Za-z0-9]','','g'));
begin
  if auth.uid() is null then raise exception 'not signed in'; end if;
  if char_length(code) <> 8 then raise exception 'enter the 8-character invite code'; end if;
  select id into gid from public.study_groups where invite_code = code;
  if gid is null then raise exception 'that invite code was not found'; end if;
  insert into public.study_group_members(group_id,user_id,role) values(gid,auth.uid(),'member') on conflict do nothing;
  return gid;
end $$;

drop function if exists public.set_study_group_goal(uuid,integer);
create or replace function public.set_study_group_goal(p_group_id uuid, p_topic_id text, p_question_ids text[], p_target integer)
returns void language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'not signed in'; end if;
  if p_target not between 1 and 10000 then raise exception 'goal must be between 1 and 10000'; end if;
  if coalesce(char_length(p_topic_id),0) not between 1 and 160 or coalesce(cardinality(p_question_ids),0) not between 1 and 2000 then
    raise exception 'choose a curriculum topic that has questions';
  end if;
  if not exists (select 1 from public.study_group_members where group_id=p_group_id and user_id=auth.uid() and role='owner') then
    raise exception 'only the group creator can change its goal';
  end if;
  insert into public.study_group_goals(group_id,topic_id,question_ids,target_correct,updated_by)
    values(p_group_id,p_topic_id,p_question_ids,p_target,auth.uid())
  on conflict (group_id) do update set topic_id=excluded.topic_id,question_ids=excluded.question_ids,
    target_correct=excluded.target_correct,updated_by=excluded.updated_by,updated_at=now();
end $$;

create or replace function public.study_group_dashboard()
returns jsonb language plpgsql security definer stable set search_path = public as $$
declare result jsonb;
begin
  if auth.uid() is null then raise exception 'not signed in'; end if;
  select coalesce(jsonb_agg(jsonb_build_object(
    'id',g.id,'name',g.name,'description',g.description,'invite_code',g.invite_code,
    'created_at',g.created_at,'is_owner',(mine.role='owner'),
    'member_count',(select count(*) from public.study_group_members mm where mm.group_id=g.id),
    'goal_target',goal.target_correct,'goal_topic',goal.topic_id,
    'weekly_correct',(select count(*) from public.answers a join public.study_group_members mm on mm.user_id=a.user_id
      where mm.group_id=g.id and a.correct and a.created_at >= now()-interval '7 days'
        and a.question_id = any(coalesce(goal.question_ids,'{}'::text[])))
  ) order by g.created_at desc),'[]'::jsonb)
  into result
  from public.study_groups g join public.study_group_members mine on mine.group_id=g.id and mine.user_id=auth.uid()
  left join public.study_group_goals goal on goal.group_id=g.id;
  return result;
end $$;

create or replace function public.study_group_detail(p_group_id uuid)
returns jsonb language plpgsql security definer stable set search_path = public as $$
declare result jsonb;
begin
  if auth.uid() is null then raise exception 'not signed in'; end if;
  if not exists (select 1 from public.study_group_members where group_id=p_group_id and user_id=auth.uid()) then
    raise exception 'you are not a member of this group';
  end if;
  select jsonb_build_object(
    'id',g.id,'name',g.name,'description',g.description,'invite_code',g.invite_code,
    'is_owner',(mine.role='owner'),'goal_target',goal.target_correct,'goal_topic',goal.topic_id,
    'weekly_correct',(select count(*) from public.answers a join public.study_group_members mm on mm.user_id=a.user_id
      where mm.group_id=g.id and a.correct and a.created_at >= now()-interval '7 days'
        and a.question_id = any(coalesce(goal.question_ids,'{}'::text[]))),
    'members',coalesce((select jsonb_agg(jsonb_build_object(
      'name',p.display_name,'role',m.role,
      'weekly_correct',(select count(*) from public.answers a where a.user_id=m.user_id and a.correct and a.created_at >= now()-interval '7 days'
        and a.question_id = any(coalesce(goal.question_ids,'{}'::text[])))
    ) order by (m.role='owner') desc,p.display_name) from public.study_group_members m
      join public.profiles p on p.id=m.user_id where m.group_id=g.id),'[]'::jsonb)
  ) into result
  from public.study_groups g
  join public.study_group_members mine on mine.group_id=g.id and mine.user_id=auth.uid()
  left join public.study_group_goals goal on goal.group_id=g.id
  where g.id=p_group_id;
  return result;
end $$;

revoke all on function public.create_study_group(text,text) from public,anon;
revoke all on function public.join_study_group(text) from public,anon;
revoke all on function public.set_study_group_goal(uuid,text,text[],integer) from public,anon;
revoke all on function public.study_group_dashboard() from public,anon;
revoke all on function public.study_group_detail(uuid) from public,anon;
grant execute on function public.create_study_group(text,text) to authenticated;
grant execute on function public.join_study_group(text) to authenticated;
grant execute on function public.set_study_group_goal(uuid,text,text[],integer) to authenticated;
grant execute on function public.study_group_dashboard() to authenticated;
grant execute on function public.study_group_detail(uuid) to authenticated;

-- Daily Challenge Web Push reminders (added after the study-group migration).
-- Safe to run again; existing reminder preferences remain unchanged and alerts default off.
alter table public.study_reminder_preferences
  add column if not exists competition_reminders boolean not null default false;

create table if not exists public.competition_reminder_deliveries (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  competition_id bigint not null references public.competitions(id) on delete cascade,
  reminder_type text not null check (reminder_type in ('competition_opening','competition_closing')),
  status text not null default 'queued' check (status in ('queued','sent','skipped','failed')),
  created_at timestamptz not null default now(),
  sent_at timestamptz,
  error_code text,
  unique (user_id, competition_id, reminder_type)
);
create index if not exists competition_reminder_deliveries_comp
  on public.competition_reminder_deliveries (competition_id, reminder_type);
alter table public.competition_reminder_deliveries enable row level security;
revoke all on public.competition_reminder_deliveries from public, anon, authenticated;
grant select, insert, update, delete on public.competition_reminder_deliveries to service_role;
grant usage, select on sequence public.competition_reminder_deliveries_id_seq to service_role;
comment on column public.study_reminder_preferences.competition_reminders is
  'Independent opt-in for Daily Challenge opening and closing Web Push alerts.';
comment on table public.competition_reminder_deliveries is
  'Server-managed per-user, per-competition reminder deduplication log.';
