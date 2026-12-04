-- DxDrill database setup. Paste this whole file into Supabase: SQL Editor -> New query -> Run.
-- Safe to run again: it only creates what is missing.

create table if not exists public.classes (
  id    text primary key,
  label text not null,
  name  text not null default '',
  level text not null
);
insert into public.classes (id, label, name, level) values
  ('u20','U20','Pioneers','400L'),
  ('u21','U21','Mavericks','300L'),
  ('u22','U22','Pacesetters','300L'),
  ('u23','U23','Nova Spires','200L'),
  ('u24','U24','Imperium','200L'),
  ('u25','U25','','200L'),
  ('u26','U26','Freshers','100L')
on conflict (id) do nothing;

create table if not exists public.profiles (
  id           uuid primary key references auth.users(id) on delete cascade,
  display_name text not null check (char_length(display_name) between 2 and 40),
  class_id     text references public.classes(id),
  is_admin     boolean not null default false,
  created_at   timestamptz not null default now()
);

create table if not exists public.answers (
  id          bigint generated always as identity primary key,
  user_id     uuid not null default auth.uid() references auth.users(id) on delete cascade,
  question_id text not null check (char_length(question_id) <= 60),
  correct     boolean not null,
  created_at  timestamptz not null default now()
);
create index if not exists answers_user_time on public.answers (user_id, created_at);
create index if not exists answers_time on public.answers (created_at);

-- MCQ attempt sync (also supplied as update-42.sql for existing installations).
-- Stable attempt IDs make retries idempotent; nullable IDs keep older clients compatible.
alter table public.answers
  add column if not exists attempt_id text;

do $
begin
  alter table public.answers
    add constraint answers_attempt_id_length
    check (attempt_id is null or char_length(attempt_id) between 8 and 80)
    not valid;
exception when duplicate_object then null;
end $;

create unique index if not exists answers_user_attempt_unique
  on public.answers (user_id, attempt_id)
  where attempt_id is not null;

create or replace function public.record_mcq_attempts(p_rows jsonb)
returns integer
language plpgsql
security definer
set search_path = pg_catalog, public, pg_temp
as $
declare
  inserted_count integer;
begin
  if auth.uid() is null then
    raise exception 'authentication required' using errcode = '42501';
  end if;

  if p_rows is null or jsonb_typeof(p_rows) <> 'array' then
    raise exception 'p_rows must be a JSON array' using errcode = '22023';
  end if;

  if jsonb_array_length(p_rows) > 200 then
    raise exception 'maximum 200 MCQ attempts per request' using errcode = '22023';
  end if;

  if exists (
    select 1
    from jsonb_to_recordset(p_rows) as x(
      attempt_id text,
      question_id text,
      correct boolean
    )
    where x.attempt_id is null
       or char_length(x.attempt_id) not between 8 and 80
       or x.question_id is null
       or char_length(x.question_id) not between 1 and 60
       or x.correct is null
  ) then
    raise exception 'invalid MCQ attempt row' using errcode = '22023';
  end if;

  insert into public.answers (user_id, attempt_id, question_id, correct)
  select auth.uid(), x.attempt_id, x.question_id, x.correct
  from jsonb_to_recordset(p_rows) as x(
    attempt_id text,
    question_id text,
    correct boolean
  )
  where not exists (
    select 1
    from public.answers a
    where a.user_id = auth.uid()
      and a.attempt_id = x.attempt_id
  )
  on conflict (user_id, attempt_id)
    where attempt_id is not null
    do nothing;

  get diagnostics inserted_count = row_count;
  return inserted_count;
end;
$;

revoke all on function public.record_mcq_attempts(jsonb) from public, anon;
grant execute on function public.record_mcq_attempts(jsonb) to authenticated;

-- Who is an admin (security definer so policies can ask without looping).
create or replace function public.is_admin() returns boolean
language sql security definer stable set search_path = public as $$
  select coalesce((select is_admin from public.profiles where id = auth.uid()), false)
$$;

-- Create a profile automatically when someone signs up.
create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
declare cls text := new.raw_user_meta_data->>'class_id';
begin
  if cls is not null and not exists (select 1 from public.classes where id = cls) then cls := null; end if;
  insert into public.profiles (id, display_name, class_id)
  values (new.id, left(coalesce(nullif(trim(new.raw_user_meta_data->>'display_name'), ''), split_part(new.email, '@', 1)), 40), cls);
  return new;
end $$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

-- Row level security: nobody sees or changes more than they should.
alter table public.classes  enable row level security;
alter table public.profiles enable row level security;
alter table public.answers  enable row level security;

drop policy if exists classes_read   on public.classes;
drop policy if exists classes_admin  on public.classes;
create policy classes_read  on public.classes for select using (true);
create policy classes_admin on public.classes for update using (public.is_admin()) with check (public.is_admin());

drop policy if exists profiles_read_own on public.profiles;
drop policy if exists profiles_update_own on public.profiles;
create policy profiles_read_own   on public.profiles for select using (id = auth.uid() or public.is_admin());
create policy profiles_update_own on public.profiles for update using (id = auth.uid()) with check (id = auth.uid());

drop policy if exists answers_insert_own on public.answers;
drop policy if exists answers_read_own   on public.answers;
create policy answers_insert_own on public.answers for insert with check (user_id = auth.uid());
create policy answers_read_own   on public.answers for select using (user_id = auth.uid() or public.is_admin());

-- Members can change only their name and class. is_admin can only be set from the SQL editor.
revoke update on public.profiles from anon, authenticated;
grant  update (display_name, class_id) on public.profiles to authenticated;
revoke update on public.classes from anon, authenticated;
grant  update (name) on public.classes to authenticated;   -- the policy above limits this to admins
grant  select on public.classes to anon, authenticated;
grant  select on public.profiles to authenticated;
grant  select, insert on public.answers to authenticated;

-- Leaderboards. Points = different questions answered correctly in the period (repeating a question does not add points).
-- p_days = 0 means all time.
create or replace function public.student_leaderboard(p_days int default 7, p_class text default null)
returns table (display_name text, class_id text, points bigint)
language sql security definer stable set search_path = public as $$
  select p.display_name, p.class_id, count(distinct a.question_id) as points
  from public.answers a join public.profiles p on p.id = a.user_id
  where a.correct and (p_days = 0 or a.created_at > now() - make_interval(days => p_days))
    and (p_class is null or p.class_id = p_class)
  group by p.id, p.display_name, p.class_id
  order by points desc, p.display_name
  limit 50
$$;

create or replace function public.class_leaderboard(p_days int default 7)
returns table (class_id text, players bigint, points bigint, per_player numeric)
language sql security definer stable set search_path = public as $$
  with u as (
    select p.class_id, p.id, count(distinct a.question_id) as pts
    from public.answers a join public.profiles p on p.id = a.user_id
    where a.correct and p.class_id is not null
      and (p_days = 0 or a.created_at > now() - make_interval(days => p_days))
    group by p.class_id, p.id
  )
  select u.class_id, count(*) as players, sum(u.pts) as points, round(sum(u.pts)::numeric / count(*), 1) as per_player
  from u group by u.class_id order by per_player desc
$$;

revoke all on function public.student_leaderboard(int, text) from public, anon;
revoke all on function public.class_leaderboard(int) from public, anon;
grant execute on function public.student_leaderboard(int, text) to authenticated;
grant execute on function public.class_leaderboard(int) to authenticated;
grant execute on function public.is_admin() to authenticated;

-- Question reports: students flag a wrong or unclear question, admins review them.
create table if not exists public.question_reports (
  id          bigint generated always as identity primary key,
  user_id     uuid not null default auth.uid() references auth.users(id) on delete cascade,
  question_id text not null check (char_length(question_id) <= 60),
  reason      text not null check (reason in ('wrong_answer','explanation','unclear','typo','other')),
  note        text not null default '' check (char_length(note) <= 500),
  status      text not null default 'open' check (status in ('open','resolved','dismissed')),
  created_at  timestamptz not null default now()
);
-- One open report per student per question (they can report again once it is closed).
create unique index if not exists question_reports_one_open
  on public.question_reports (user_id, question_id) where status = 'open';
create index if not exists question_reports_status on public.question_reports (status, created_at);

alter table public.question_reports enable row level security;
drop policy if exists reports_insert_own  on public.question_reports;
drop policy if exists reports_read        on public.question_reports;
drop policy if exists reports_admin_close on public.question_reports;
create policy reports_insert_own  on public.question_reports for insert with check (user_id = auth.uid());
create policy reports_read        on public.question_reports for select using (user_id = auth.uid() or public.is_admin());
create policy reports_admin_close on public.question_reports for update using (public.is_admin()) with check (public.is_admin());

revoke update on public.question_reports from anon, authenticated;
grant  update (status) on public.question_reports to authenticated;   -- the policy above limits this to admins
grant  select, insert on public.question_reports to authenticated;

-- ===== Update 1 (leaderboard hardening) =====
-- 1. The list of real questions. Only these count on leaderboards.
create table if not exists public.valid_questions (
  id text primary key check (char_length(id) <= 60)
);
alter table public.valid_questions enable row level security;   -- no policies: students cannot read or change it
revoke all on public.valid_questions from anon, authenticated;

-- The admin's "Sync questions" button on the Account page fills the list.
create or replace function public.sync_question_ids(p_ids text[]) returns int
language plpgsql security definer set search_path = public as $$
declare n int;
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  insert into public.valid_questions (id)
    select distinct x from unnest(p_ids) as x where x is not null and char_length(x) between 1 and 60
    on conflict do nothing;
  select count(*) into n from public.valid_questions;
  return n;
end $$;
revoke all on function public.sync_question_ids(text[]) from public, anon;
grant execute on function public.sync_question_ids(text[]) to authenticated;

-- 2. Leaderboards count only real questions.
create or replace function public.student_leaderboard(p_days int default 7, p_class text default null)
returns table (display_name text, class_id text, points bigint)
language sql security definer stable set search_path = public as $$
  select p.display_name, p.class_id, count(distinct a.question_id) as points
  from public.answers a
  join public.valid_questions v on v.id = a.question_id
  join public.profiles p on p.id = a.user_id
  where a.correct and (p_days = 0 or a.created_at > now() - make_interval(days => p_days))
    and (p_class is null or p.class_id = p_class)
  group by p.id, p.display_name, p.class_id
  order by points desc, p.display_name
  limit 50
$$;

create or replace function public.class_leaderboard(p_days int default 7)
returns table (class_id text, players bigint, points bigint, per_player numeric)
language sql security definer stable set search_path = public as $$
  with u as (
    select p.class_id, p.id, count(distinct a.question_id) as pts
    from public.answers a
    join public.valid_questions v on v.id = a.question_id
    join public.profiles p on p.id = a.user_id
    where a.correct and p.class_id is not null
      and (p_days = 0 or a.created_at > now() - make_interval(days => p_days))
    group by p.class_id, p.id
  )
  select u.class_id, count(*) as players, sum(u.pts) as points, round(sum(u.pts)::numeric / count(*), 1) as per_player
  from u group by u.class_id order by per_player desc
$$;
revoke all on function public.student_leaderboard(int, text) from public, anon;
revoke all on function public.class_leaderboard(int) from public, anon;
grant execute on function public.student_leaderboard(int, text) to authenticated;
grant execute on function public.class_leaderboard(int) to authenticated;

-- 3. Daily limits per student, so nobody can flood the tables.
create or replace function public.limit_daily_inserts() returns trigger
language plpgsql security definer set search_path = public as $$
declare n int; cap int := tg_argv[0]::int;
begin
  execute format('select count(*) from public.%I where user_id = $1 and created_at > now() - interval ''1 day''', tg_table_name)
    into n using new.user_id;
  if n >= cap then raise exception 'daily limit reached'; end if;
  return new;
end $$;

drop trigger if exists answers_daily_limit on public.answers;
create trigger answers_daily_limit before insert on public.answers
  for each row execute function public.limit_daily_inserts(1500);

drop trigger if exists reports_daily_limit on public.question_reports;
create trigger reports_daily_limit before insert on public.question_reports
  for each row execute function public.limit_daily_inserts(30);

-- 4. Names cannot contain hidden or control characters.
do $$ begin
  alter table public.profiles add constraint display_name_clean check (display_name !~ '[[:cntrl:]]') not valid;
exception when duplicate_object then null; end $$;

-- ===== Update 2 (admin member tools) =====
-- The admin can fix other members' name and class (members still only change their own).
drop policy if exists profiles_admin_update on public.profiles;
create policy profiles_admin_update on public.profiles for update using (public.is_admin()) with check (public.is_admin());

-- Member list for the admin: search by name or email, optional class filter, newest first.
create or replace function public.admin_members(p_search text default '', p_class text default null, p_limit int default 50)
returns table (user_id uuid, display_name text, class_id text, email text, points bigint, answers_total bigint, joined timestamptz, is_admin boolean)
language plpgsql security definer stable set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  return query
  select p.id, p.display_name, p.class_id, u.email::text,
    (select count(distinct a.question_id) from public.answers a join public.valid_questions v on v.id = a.question_id where a.user_id = p.id and a.correct),
    (select count(*) from public.answers a where a.user_id = p.id),
    p.created_at, p.is_admin
  from public.profiles p join auth.users u on u.id = p.id
  where (coalesce(p_class, '') = '' or p.class_id = p_class)
    and (coalesce(p_search, '') = '' or p.display_name ilike '%' || p_search || '%' or u.email ilike '%' || p_search || '%')
  order by p.created_at desc
  limit least(greatest(p_limit, 1), 200);
end $$;

create or replace function public.admin_class_counts()
returns table (class_id text, members bigint)
language plpgsql security definer stable set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  return query select p.class_id, count(*) from public.profiles p group by p.class_id order by p.class_id;
end $$;

-- Remove a member and everything they scored (their answers and reports go with them). Admins cannot be removed here.
create or replace function public.admin_remove_member(p_id uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  if p_id = auth.uid() or exists (select 1 from public.profiles where id = p_id and is_admin) then raise exception 'not allowed'; end if;
  delete from auth.users where id = p_id;
end $$;

-- Keep the member, delete all their scores (for a cheater you want to warn first).
create or replace function public.admin_clear_points(p_id uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  delete from public.answers where user_id = p_id;
end $$;

revoke all on function public.admin_members(text, text, int) from public, anon;
revoke all on function public.admin_class_counts() from public, anon;
revoke all on function public.admin_remove_member(uuid) from public, anon;
revoke all on function public.admin_clear_points(uuid) from public, anon;
grant execute on function public.admin_members(text, text, int) to authenticated;
grant execute on function public.admin_class_counts() to authenticated;
grant execute on function public.admin_remove_member(uuid) to authenticated;
grant execute on function public.admin_clear_points(uuid) to authenticated;

-- ===== Update 3 (polls) =====
create table if not exists public.polls (
  id           bigint generated always as identity primary key,
  question     text not null check (char_length(question) between 3 and 200),
  allow_change boolean not null default true,
  closes_at    timestamptz,
  is_closed    boolean not null default false,
  created_at   timestamptz not null default now()
);
create table if not exists public.poll_options (
  id       bigint generated always as identity primary key,
  poll_id  bigint not null references public.polls(id) on delete cascade,
  label    text not null check (char_length(label) between 1 and 80),
  position int not null default 0
);
create index if not exists poll_options_poll on public.poll_options (poll_id);
create table if not exists public.poll_votes (
  poll_id    bigint not null references public.polls(id) on delete cascade,
  user_id    uuid not null default auth.uid() references auth.users(id) on delete cascade,
  option_id  bigint not null references public.poll_options(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (poll_id, user_id)
);
create index if not exists poll_votes_option on public.poll_votes (option_id);

-- Students suggest polls; the admin reads them.
create table if not exists public.poll_suggestions (
  id         bigint generated always as identity primary key,
  user_id    uuid not null default auth.uid() references auth.users(id) on delete cascade,
  text       text not null check (char_length(text) between 5 and 200),
  status     text not null default 'open' check (status in ('open','used','dismissed')),
  created_at timestamptz not null default now()
);

alter table public.polls             enable row level security;
alter table public.poll_options      enable row level security;
alter table public.poll_votes        enable row level security;
alter table public.poll_suggestions  enable row level security;

drop policy if exists polls_read    on public.polls;
drop policy if exists options_read  on public.poll_options;
drop policy if exists votes_own     on public.poll_votes;
drop policy if exists sugg_insert   on public.poll_suggestions;
drop policy if exists sugg_read     on public.poll_suggestions;
drop policy if exists sugg_update   on public.poll_suggestions;
create policy polls_read   on public.polls        for select to authenticated using (true);
create policy options_read on public.poll_options for select to authenticated using (true);
create policy votes_own    on public.poll_votes   for select to authenticated using (user_id = auth.uid());   -- you only see your own vote; results come from poll_results()
create policy sugg_insert  on public.poll_suggestions for insert to authenticated with check (user_id = auth.uid());
create policy sugg_read    on public.poll_suggestions for select to authenticated using (user_id = auth.uid() or public.is_admin());
create policy sugg_update  on public.poll_suggestions for update to authenticated using (public.is_admin()) with check (public.is_admin());

revoke all on public.polls, public.poll_options, public.poll_votes, public.poll_suggestions from anon, authenticated;
grant select on public.polls, public.poll_options, public.poll_votes to authenticated;
grant select, insert on public.poll_suggestions to authenticated;
grant update (status) on public.poll_suggestions to authenticated;   -- the policy limits this to admins

drop trigger if exists sugg_daily_limit on public.poll_suggestions;
create trigger sugg_daily_limit before insert on public.poll_suggestions
  for each row execute function public.limit_daily_inserts(5);

-- Voting goes through this function so the rules cannot be bypassed.
create or replace function public.cast_vote(p_poll bigint, p_option bigint) returns void
language plpgsql security definer set search_path = public as $$
declare pl public.polls%rowtype;
begin
  if auth.uid() is null then raise exception 'not allowed'; end if;
  select * into pl from public.polls where id = p_poll;
  if not found then raise exception 'poll not found'; end if;
  if pl.is_closed or (pl.closes_at is not null and pl.closes_at <= now()) then raise exception 'poll closed'; end if;
  if not exists (select 1 from public.poll_options where id = p_option and poll_id = p_poll) then raise exception 'bad option'; end if;
  if exists (select 1 from public.poll_votes where poll_id = p_poll and user_id = auth.uid()) then
    if not pl.allow_change then raise exception 'already voted'; end if;
    update public.poll_votes set option_id = p_option, created_at = now() where poll_id = p_poll and user_id = auth.uid();
  else
    insert into public.poll_votes (poll_id, user_id, option_id) values (p_poll, auth.uid(), p_option);
  end if;
end $$;

-- Results are only shown to people who voted, when a poll is closed, and to the admin.
create or replace function public.poll_results(p_poll_ids bigint[])
returns table (poll_id bigint, option_id bigint, votes bigint, class_votes bigint)
language sql security definer stable set search_path = public as $$
  with me as (select class_id from public.profiles where id = auth.uid()),
  allowed as (
    select p.id from public.polls p
    where p.id = any(p_poll_ids) and auth.uid() is not null and (
      public.is_admin() or p.is_closed or (p.closes_at is not null and p.closes_at <= now())
      or exists (select 1 from public.poll_votes v where v.poll_id = p.id and v.user_id = auth.uid()))
  )
  select o.poll_id, o.id, count(v.user_id),
         count(v.user_id) filter (where pr.class_id is not null and pr.class_id = (select class_id from me))
  from public.poll_options o
  join allowed a on a.id = o.poll_id
  left join public.poll_votes v on v.option_id = o.id
  left join public.profiles pr on pr.id = v.user_id
  group by o.poll_id, o.id
$$;

create or replace function public.admin_create_poll(p_question text, p_options text[], p_closes timestamptz default null, p_allow_change boolean default true)
returns bigint
language plpgsql security definer set search_path = public as $$
declare pid bigint; opts text[];
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  select array_agg(trim(x)) into opts from unnest(p_options) as x where trim(x) <> '';
  if opts is null or array_length(opts, 1) < 2 or array_length(opts, 1) > 5 then raise exception 'a poll needs 2 to 5 options'; end if;
  insert into public.polls (question, allow_change, closes_at) values (trim(p_question), p_allow_change, p_closes) returning id into pid;
  insert into public.poll_options (poll_id, label, position)
    select pid, left(o.label, 80), o.ord from unnest(opts) with ordinality as o(label, ord);
  return pid;
end $$;

create or replace function public.admin_set_poll_closed(p_id bigint, p_closed boolean) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  update public.polls set is_closed = p_closed, closes_at = case when p_closed then closes_at else null end where id = p_id;
end $$;

create or replace function public.admin_delete_poll(p_id bigint) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  delete from public.polls where id = p_id;
end $$;

revoke all on function public.cast_vote(bigint, bigint) from public, anon;
revoke all on function public.poll_results(bigint[]) from public, anon;
revoke all on function public.admin_create_poll(text, text[], timestamptz, boolean) from public, anon;
revoke all on function public.admin_set_poll_closed(bigint, boolean) from public, anon;
revoke all on function public.admin_delete_poll(bigint) from public, anon;
grant execute on function public.cast_vote(bigint, bigint) to authenticated;
grant execute on function public.poll_results(bigint[]) to authenticated;
grant execute on function public.admin_create_poll(text, text[], timestamptz, boolean) to authenticated;
grant execute on function public.admin_set_poll_closed(bigint, boolean) to authenticated;
grant execute on function public.admin_delete_poll(bigint) to authenticated;

-- ===== Update 4 (window competitions) =====
-- 1. The hidden question bank. Students can never read this table; only the functions below can.
create table if not exists public.competition_questions (
  id         text primary key check (char_length(id) <= 60),
  pool       text not null default 'general' check (char_length(pool) <= 40),
  q          text not null check (char_length(q) between 3 and 1000),
  options    text[] not null check (array_length(options, 1) = 4),
  answer     int  not null check (answer between 0 and 3),
  explain    text not null default '' check (char_length(explain) <= 2000),
  created_at timestamptz not null default now()
);

create table if not exists public.competitions (
  id               bigint generated always as identity primary key,
  name             text not null check (char_length(name) between 3 and 80),
  opens_at         timestamptz not null,
  closes_at        timestamptz not null,
  n_questions      int not null check (n_questions between 1 and 100),
  seconds_per_q    int not null check (seconds_per_q between 5 and 300),
  pool             text,                       -- null = draw from the whole bank
  created_at       timestamptz not null default now(),
  check (closes_at > opens_at)
);

create table if not exists public.competition_entries (
  id             bigint generated always as identity primary key,
  competition_id bigint not null references public.competitions(id) on delete cascade,
  user_id        uuid not null references auth.users(id) on delete cascade,
  qids           text[] not null,
  current_idx    int not null default 0,
  q_started_at   timestamptz not null default now(),
  deadline_at    timestamptz not null,
  started_at     timestamptz not null default now(),
  finished_at    timestamptz,
  score          int not null default 0,
  total_ms       bigint not null default 0,
  unique (competition_id, user_id)
);
create table if not exists public.competition_answers (
  entry_id    bigint not null references public.competition_entries(id) on delete cascade,
  idx         int not null,
  question_id text not null,
  choice      int not null,                    -- -1 = ran out of time
  correct     boolean not null,
  ms          bigint not null,
  primary key (entry_id, idx)
);

alter table public.competition_questions enable row level security;
alter table public.competitions          enable row level security;
alter table public.competition_entries  enable row level security;
alter table public.competition_answers  enable row level security;

drop policy if exists comps_read   on public.competitions;
drop policy if exists entries_read on public.competition_entries;
create policy comps_read   on public.competitions        for select to authenticated using (true);
create policy entries_read on public.competition_entries for select to authenticated using (user_id = auth.uid() or public.is_admin());

-- Students may see that they started or finished. They may NOT read score, questions or answers.
revoke all on public.competition_questions, public.competitions, public.competition_entries, public.competition_answers from anon, authenticated;
grant select on public.competitions to authenticated;
grant select (id, competition_id, user_id, current_idx, started_at, finished_at) on public.competition_entries to authenticated;

-- 2. Internal: apply timeouts and the closing time to one entry.
create or replace function public._comp_tick(p_entry bigint) returns void
language plpgsql security definer set search_path = public as $$
declare e public.competition_entries; c public.competitions;
begin
  select * into e from public.competition_entries where id = p_entry for update;
  if not found or e.finished_at is not null then return; end if;
  select * into c from public.competitions where id = e.competition_id;
  if now() > c.closes_at then
    update public.competition_entries set finished_at = now() where id = e.id;
    return;
  end if;
  if now() > e.deadline_at + interval '1 second' then
    insert into public.competition_answers (entry_id, idx, question_id, choice, correct, ms)
      values (e.id, e.current_idx, e.qids[e.current_idx + 1], -1, false, c.seconds_per_q * 1000);
    update public.competition_entries set
      current_idx = current_idx + 1,
      total_ms = total_ms + c.seconds_per_q * 1000,
      finished_at = case when current_idx + 1 >= c.n_questions then now() else null end,
      q_started_at = now(),
      deadline_at = now() + make_interval(secs => c.seconds_per_q)
    where id = e.id;
  end if;
end $$;

-- 3. What the student sees: the current question WITHOUT its answer.
create or replace function public.comp_state(p_comp bigint)
returns table (state text, q_idx int, q_total int, q_text text, q_options text[], secs_left numeric)
language plpgsql security definer set search_path = public as $$
declare c public.competitions; e public.competition_entries;
begin
  if auth.uid() is null then raise exception 'not allowed'; end if;
  select * into c from public.competitions where id = p_comp;
  if not found then raise exception 'competition not found'; end if;
  select * into e from public.competition_entries where competition_id = p_comp and user_id = auth.uid();
  if not found then
    return query select 'none'::text, 0, c.n_questions, null::text, null::text[], 0::numeric; return;
  end if;
  perform public._comp_tick(e.id);
  select * into e from public.competition_entries where id = e.id;
  if e.finished_at is not null then
    return query select 'finished'::text, e.current_idx, c.n_questions, null::text, null::text[], 0::numeric; return;
  end if;
  return query select 'question'::text, e.current_idx, c.n_questions, cq.q, cq.options,
                      greatest(0, extract(epoch from (e.deadline_at - now())))::numeric
               from public.competition_questions cq where cq.id = e.qids[e.current_idx + 1];
end $$;

create or replace function public.comp_start(p_comp bigint)
returns table (state text, q_idx int, q_total int, q_text text, q_options text[], secs_left numeric)
language plpgsql security definer set search_path = public as $$
declare c public.competitions; ids text[];
begin
  if auth.uid() is null then raise exception 'not allowed'; end if;
  select * into c from public.competitions where id = p_comp;
  if not found then raise exception 'competition not found'; end if;
  if exists (select 1 from public.competition_entries where competition_id = p_comp and user_id = auth.uid()) then
    return query select * from public.comp_state(p_comp); return;          -- resume
  end if;
  if now() < c.opens_at then raise exception 'not open yet'; end if;
  if now() + make_interval(secs => c.n_questions * c.seconds_per_q + 30) > c.closes_at then raise exception 'too late to start'; end if;
  select array_agg(s.id) into ids from (
    select cq.id from public.competition_questions cq where c.pool is null or cq.pool = c.pool order by random() limit c.n_questions) s;
  if coalesce(array_length(ids, 1), 0) < c.n_questions then raise exception 'not enough questions'; end if;
  insert into public.competition_entries (competition_id, user_id, qids, q_started_at, deadline_at)
    values (p_comp, auth.uid(), ids, now(), now() + make_interval(secs => c.seconds_per_q))
    on conflict do nothing;
  return query select * from public.comp_state(p_comp);
end $$;

-- p_choice -1 means the student ran out of time. The result of an answer is never shown during the competition.
create or replace function public.comp_answer(p_comp bigint, p_idx int, p_choice int)
returns table (state text, q_idx int, q_total int, q_text text, q_options text[], secs_left numeric)
language plpgsql security definer set search_path = public as $$
declare c public.competitions; e public.competition_entries; ans int; ok boolean; spent bigint;
begin
  if auth.uid() is null then raise exception 'not allowed'; end if;
  select * into c from public.competitions where id = p_comp;
  if not found then raise exception 'competition not found'; end if;
  select * into e from public.competition_entries where competition_id = p_comp and user_id = auth.uid();
  if not found then raise exception 'not started'; end if;
  perform public._comp_tick(e.id);
  select * into e from public.competition_entries where id = e.id for update;
  if e.finished_at is not null or p_idx <> e.current_idx then
    return query select * from public.comp_state(p_comp); return;           -- late or repeated click: ignored
  end if;
  select cq.answer into ans from public.competition_questions cq where cq.id = e.qids[e.current_idx + 1];
  spent := least(c.seconds_per_q * 1000, greatest(0, (extract(epoch from (now() - e.q_started_at)) * 1000)::bigint));
  ok := p_choice between 0 and 3 and p_choice = ans and now() <= e.deadline_at + interval '1 second';
  insert into public.competition_answers (entry_id, idx, question_id, choice, correct, ms)
    values (e.id, e.current_idx, e.qids[e.current_idx + 1], p_choice, ok, spent);
  update public.competition_entries set
    score = score + case when ok then 1 else 0 end,
    total_ms = total_ms + spent,
    current_idx = current_idx + 1,
    finished_at = case when current_idx + 1 >= c.n_questions then now() else null end,
    q_started_at = now(),
    deadline_at = now() + make_interval(secs => c.seconds_per_q)
  where id = e.id;
  return query select * from public.comp_state(p_comp);
end $$;

-- 4. Results: only after the competition closes (the admin can look any time). Admin entries are left out.
create or replace function public.comp_leaderboard(p_comp bigint)
returns table (display_name text, class_id text, score int, total_ms bigint, q_total int)
language plpgsql security definer stable set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'not allowed'; end if;
  if not (public.is_admin() or exists (select 1 from public.competitions where id = p_comp and closes_at <= now())) then raise exception 'results not open'; end if;
  return query
    select p.display_name, p.class_id, e.score, e.total_ms, c.n_questions
    from public.competition_entries e join public.profiles p on p.id = e.user_id join public.competitions c on c.id = e.competition_id
    where e.competition_id = p_comp and not p.is_admin
    order by e.score desc, e.total_ms asc, e.started_at asc limit 100;
end $$;

create or replace function public.comp_class_board(p_comp bigint)
returns table (class_id text, participants bigint, avg_score numeric, total_score bigint)
language plpgsql security definer stable set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'not allowed'; end if;
  if not (public.is_admin() or exists (select 1 from public.competitions where id = p_comp and closes_at <= now())) then raise exception 'results not open'; end if;
  return query
    select p.class_id, count(*), round(avg(e.score), 1), sum(e.score)::bigint
    from public.competition_entries e join public.profiles p on p.id = e.user_id
    where e.competition_id = p_comp and not p.is_admin and p.class_id is not null
    group by p.class_id order by avg(e.score) desc;
end $$;

create or replace function public.comp_my_result(p_comp bigint)
returns table (score int, q_total int, my_rank bigint, participants bigint, total_ms bigint)
language plpgsql security definer stable set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'not allowed'; end if;
  if not (public.is_admin() or exists (select 1 from public.competitions where id = p_comp and closes_at <= now())) then raise exception 'results not open'; end if;
  return query
    with r as (
      select e.user_id, e.score, e.total_ms, rank() over (order by e.score desc, e.total_ms asc) as rk
      from public.competition_entries e join public.profiles p on p.id = e.user_id
      where e.competition_id = p_comp and not p.is_admin)
    select r.score, (select n_questions from public.competitions where id = p_comp), r.rk, (select count(*) from r), r.total_ms
    from r where r.user_id = auth.uid();
end $$;

create or replace function public.comp_review(p_comp bigint)
returns table (idx int, q_text text, q_options text[], right_answer int, explain text, your_choice int, was_correct boolean)
language plpgsql security definer stable set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'not allowed'; end if;
  if not (public.is_admin() or exists (select 1 from public.competitions where id = p_comp and closes_at <= now())) then raise exception 'results not open'; end if;
  return query
    select a.idx, cq.q, cq.options, cq.answer, cq.explain, a.choice, a.correct
    from public.competition_entries e join public.competition_answers a on a.entry_id = e.id
    join public.competition_questions cq on cq.id = a.question_id
    where e.competition_id = p_comp and e.user_id = auth.uid() order by a.idx;
end $$;

-- 5. Admin tools.
create or replace function public.admin_import_comp_questions(p_items jsonb, p_pool text default 'general') returns int
language plpgsql security definer set search_path = public as $$
declare it jsonb; n int := 0; opts text[]; pl text := left(coalesce(nullif(trim(p_pool), ''), 'general'), 40);
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  if jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items) > 300 then raise exception 'send an array of up to 300 questions'; end if;
  for it in select * from jsonb_array_elements(p_items) loop
    select array_agg(x) into opts from jsonb_array_elements_text(it->'options') as x;
    if opts is null or array_length(opts, 1) <> 4 then raise exception 'question % needs exactly 4 options', coalesce(it->>'id', '?'); end if;
    insert into public.competition_questions (id, pool, q, options, answer, explain)
      values (left(it->>'id', 60), pl, it->>'q', opts, (it->>'answer')::int, coalesce(it->>'explain', ''))
    on conflict (id) do update set pool = excluded.pool, q = excluded.q, options = excluded.options, answer = excluded.answer, explain = excluded.explain;
    n := n + 1;
  end loop;
  return n;
end $$;

create or replace function public.admin_comp_bank() returns table (pool text, questions bigint)
language plpgsql security definer stable set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  return query select cq.pool, count(*) from public.competition_questions cq group by cq.pool order by cq.pool;
end $$;

create or replace function public.admin_delete_comp_pool(p_pool text) returns int
language plpgsql security definer set search_path = public as $$
declare n int;
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  delete from public.competition_questions where pool = p_pool;
  get diagnostics n = row_count; return n;
end $$;

create or replace function public.admin_create_competition(p_name text, p_opens timestamptz, p_closes timestamptz, p_n int, p_sec int, p_pool text default null) returns bigint
language plpgsql security definer set search_path = public as $$
declare cid bigint; have int;
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  select count(*) into have from public.competition_questions cq where coalesce(p_pool, '') = '' or cq.pool = p_pool;
  if have < p_n then raise exception 'not enough questions in the bank (have %)', have; end if;
  insert into public.competitions (name, opens_at, closes_at, n_questions, seconds_per_q, pool)
    values (trim(p_name), p_opens, p_closes, p_n, p_sec, nullif(p_pool, '')) returning id into cid;
  return cid;
end $$;

create or replace function public.admin_end_competition(p_id bigint) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  update public.competitions set closes_at = greatest(opens_at + interval '1 second', now()) where id = p_id and closes_at > now();
end $$;

create or replace function public.admin_delete_competition(p_id bigint) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  delete from public.competitions where id = p_id;
end $$;

-- 6. Who may call what.
revoke all on function public._comp_tick(bigint) from public, anon, authenticated;
revoke all on function public.comp_state(bigint), public.comp_start(bigint), public.comp_answer(bigint, int, int),
  public.comp_leaderboard(bigint), public.comp_class_board(bigint), public.comp_my_result(bigint), public.comp_review(bigint),
  public.admin_import_comp_questions(jsonb, text), public.admin_comp_bank(), public.admin_delete_comp_pool(text),
  public.admin_create_competition(text, timestamptz, timestamptz, int, int, text), public.admin_end_competition(bigint),
  public.admin_delete_competition(bigint) from public, anon;
grant execute on function public.comp_state(bigint), public.comp_start(bigint), public.comp_answer(bigint, int, int),
  public.comp_leaderboard(bigint), public.comp_class_board(bigint), public.comp_my_result(bigint), public.comp_review(bigint),
  public.admin_import_comp_questions(jsonb, text), public.admin_comp_bank(), public.admin_delete_comp_pool(text),
  public.admin_create_competition(text, timestamptz, timestamptz, int, int, text), public.admin_end_competition(bigint),
  public.admin_delete_competition(bigint) to authenticated;

-- AFTER you sign up on the site, make yourself the admin (put your own email in):
-- update public.profiles set is_admin = true where id = (select id from auth.users where email = 'YOUR-EMAIL-HERE');

-- ===== Update 5 (live rooms) =====
create table if not exists public.rooms (
  id            bigint generated always as identity primary key,
  code          text not null unique,
  host_id       uuid not null references auth.users(id) on delete cascade,
  name          text not null check (char_length(name) between 2 and 60),
  pace          text not null check (pace in ('host','auto')),
  seconds_per_q int  not null check (seconds_per_q between 5 and 300),
  n_questions   int  not null check (n_questions between 1 and 50),
  status        text not null default 'lobby' check (status in ('lobby','question','reveal','finished')),
  cur_idx       int  not null default -1,
  q_started_at  timestamptz,
  reveal_at     timestamptz,
  created_at    timestamptz not null default now()
);
create table if not exists public.room_questions (
  room_id bigint not null references public.rooms(id) on delete cascade,
  idx     int not null,
  q       text not null,
  options text[] not null check (array_length(options, 1) = 4),
  answer  int not null check (answer between 0 and 3),
  explain text not null default '',
  primary key (room_id, idx)
);
create table if not exists public.room_players (
  room_id   bigint not null references public.rooms(id) on delete cascade,
  user_id   uuid not null references auth.users(id) on delete cascade,
  joined_at timestamptz not null default now(),
  score     int not null default 0,
  primary key (room_id, user_id)
);
create table if not exists public.room_answers (
  room_id bigint not null,
  idx     int not null,
  user_id uuid not null,
  choice  int not null,
  correct boolean not null,
  points  int not null,
  ms      bigint not null,
  primary key (room_id, idx, user_id),
  foreign key (room_id, user_id) references public.room_players(room_id, user_id) on delete cascade
);
alter table public.rooms          enable row level security;
alter table public.room_questions enable row level security;
alter table public.room_players   enable row level security;
alter table public.room_answers   enable row level security;
revoke all on public.rooms, public.room_questions, public.room_players, public.room_answers from anon, authenticated;   -- everything goes through the functions below

-- Internal: moves the room on when the clock says so (question time up; auto pace shows the answer for 7 seconds, then continues).
create or replace function public._room_tick(p_room bigint) returns void
language plpgsql security definer set search_path = public as $$
declare r public.rooms; changed boolean := true; guard int := 0;
begin
  select * into r from public.rooms where id = p_room for update;
  if not found then return; end if;
  while changed and guard < 60 loop
    changed := false; guard := guard + 1;
    if r.status = 'question' and now() >= r.q_started_at + make_interval(secs => r.seconds_per_q) then
      update public.rooms set status = 'reveal', reveal_at = r.q_started_at + make_interval(secs => r.seconds_per_q) where id = r.id returning * into r;
      changed := true;
    elsif r.status = 'reveal' and r.pace = 'auto' and now() >= r.reveal_at + interval '7 seconds' then
      if r.cur_idx + 1 >= r.n_questions then
        update public.rooms set status = 'finished' where id = r.id returning * into r;
      else
        update public.rooms set status = 'question', cur_idx = cur_idx + 1, q_started_at = greatest(r.reveal_at + interval '7 seconds', r.q_started_at) where id = r.id returning * into r;
      end if;
      changed := true;
    end if;
  end loop;
end $$;

-- What a phone (or the host screen) sees. The right answer appears only at the reveal.
create or replace function public.room_state(p_room bigint)
returns table (room_id bigint, name text, pace text, sec int, n int, status text, cur_idx int, q_text text, q_options text[],
               secs_left numeric, reveal_left numeric, players bigint, answered bigint, right_answer int, explain text,
               my_choice int, my_points int, my_score int, my_rank bigint, option_counts int[], is_host boolean)
language plpgsql security definer set search_path = public as $$
declare r public.rooms; me int := null; isn boolean; qrow public.room_questions; mine public.room_answers; ps public.room_players;
begin
  if auth.uid() is null then raise exception 'not allowed'; end if;
  perform public._room_tick(p_room);
  select * into r from public.rooms where id = p_room;
  if not found then raise exception 'room not found'; end if;
  isn := (r.host_id = auth.uid());
  select * into ps from public.room_players rp0 where rp0.room_id = r.id and rp0.user_id = auth.uid();
  if not isn and not found and not public.is_admin() then raise exception 'not in room'; end if;
  if r.cur_idx >= 0 then select * into qrow from public.room_questions where room_questions.room_id = r.id and idx = r.cur_idx; end if;
  select * into mine from public.room_answers where room_answers.room_id = r.id and idx = r.cur_idx and user_id = auth.uid();
  return query select r.id, r.name, r.pace, r.seconds_per_q, r.n_questions, r.status, r.cur_idx,
    case when r.status in ('question','reveal') or (r.status = 'finished' and r.cur_idx >= 0) then qrow.q end,
    case when r.status in ('question','reveal') or (r.status = 'finished' and r.cur_idx >= 0) then qrow.options end,
    case when r.status = 'question' then greatest(0, extract(epoch from (r.q_started_at + make_interval(secs => r.seconds_per_q) - now())))::numeric else 0::numeric end,
    case when r.status = 'reveal' and r.pace = 'auto' then greatest(0, 7 - extract(epoch from (now() - r.reveal_at)))::numeric else 0::numeric end,
    (select count(*) from public.room_players rp where rp.room_id = r.id),
    (select count(*) from public.room_answers ra where ra.room_id = r.id and ra.idx = r.cur_idx),
    case when r.status in ('reveal','finished') then qrow.answer end,
    case when r.status in ('reveal','finished') then qrow.explain end,
    mine.choice,
    case when r.status in ('reveal','finished') then mine.points end,
    coalesce(ps.score, 0),
    case when ps.user_id is not null then 1 + (select count(*) from public.room_players rp where rp.room_id = r.id and rp.score > ps.score) end,
    case when r.status in ('reveal','finished') then (select array_agg(c order by g) from (
        select g, count(a.user_id)::int as c from generate_series(0, 3) g
        left join public.room_answers a on a.room_id = r.id and a.idx = r.cur_idx and a.choice = g group by g) s) end,
    isn;
end $$;

create or replace function public.room_join(p_code text)
returns table (room_id bigint)
language plpgsql security definer set search_path = public as $$
declare r public.rooms;
begin
  if auth.uid() is null then raise exception 'not allowed'; end if;
  select * into r from public.rooms where code = upper(trim(p_code));
  if not found then raise exception 'room not found'; end if;
  if r.status = 'finished' then raise exception 'room finished'; end if;
  if not exists (select 1 from public.room_players where room_players.room_id = r.id and user_id = auth.uid())
     and (select count(*) from public.room_players where room_players.room_id = r.id) >= 150 then raise exception 'room full'; end if;
  insert into public.room_players (room_id, user_id) values (r.id, auth.uid()) on conflict do nothing;
  return query select r.id;
end $$;

create or replace function public.room_answer(p_room bigint, p_idx int, p_choice int) returns void
language plpgsql security definer set search_path = public as $$
declare r public.rooms; ans int; spent bigint; ok boolean; pts int;
begin
  if auth.uid() is null then raise exception 'not allowed'; end if;
  perform public._room_tick(p_room);
  select * into r from public.rooms where id = p_room;
  if not found or r.status <> 'question' or r.cur_idx <> p_idx then return; end if;                 -- too late or stale: ignored
  if not exists (select 1 from public.room_players where room_id = p_room and user_id = auth.uid()) then raise exception 'not in room'; end if;
  if now() > r.q_started_at + make_interval(secs => r.seconds_per_q) + interval '1 second' then return; end if;
  select answer into ans from public.room_questions where room_id = p_room and idx = p_idx;
  spent := least(r.seconds_per_q * 1000, greatest(0, (extract(epoch from (now() - r.q_started_at)) * 1000)::bigint));
  ok := p_choice between 0 and 3 and p_choice = ans;
  pts := case when ok then 500 + round(500 * greatest(0, 1 - spent / (r.seconds_per_q * 1000.0)))::int else 0 end;
  insert into public.room_answers (room_id, idx, user_id, choice, correct, points, ms)
    values (p_room, p_idx, auth.uid(), p_choice, ok, pts, spent) on conflict do nothing;       -- the first answer counts
  if found then update public.room_players set score = score + pts where room_id = p_room and user_id = auth.uid(); end if;
end $$;

create or replace function public.room_board(p_room bigint)
returns table (display_name text, class_id text, score int)
language plpgsql security definer stable set search_path = public as $$
declare r public.rooms;
begin
  if auth.uid() is null then raise exception 'not allowed'; end if;
  select * into r from public.rooms where id = p_room;
  if not found then raise exception 'room not found'; end if;
  if not (r.host_id = auth.uid() or public.is_admin() or (r.status in ('reveal','finished') and exists (select 1 from public.room_players where room_id = p_room and user_id = auth.uid()))) then raise exception 'not allowed'; end if;
  return query select p.display_name, p.class_id, rp.score from public.room_players rp join public.profiles p on p.id = rp.user_id
    where rp.room_id = p_room order by rp.score desc, p.display_name limit 10;
end $$;

create or replace function public.room_class_board(p_room bigint)
returns table (class_id text, players bigint, avg_score numeric)
language plpgsql security definer stable set search_path = public as $$
declare r public.rooms;
begin
  if auth.uid() is null then raise exception 'not allowed'; end if;
  select * into r from public.rooms where id = p_room;
  if not found then raise exception 'room not found'; end if;
  if not (r.host_id = auth.uid() or public.is_admin() or (r.status = 'finished' and exists (select 1 from public.room_players where room_id = p_room and user_id = auth.uid()))) then raise exception 'not allowed'; end if;
  return query select p.class_id, count(*), round(avg(rp.score), 0) from public.room_players rp join public.profiles p on p.id = rp.user_id
    where rp.room_id = p_room and p.class_id is not null group by p.class_id order by avg(rp.score) desc;
end $$;

-- Host controls.
create or replace function public._room_host(p_room bigint) returns public.rooms
language plpgsql security definer set search_path = public as $$
declare r public.rooms;
begin
  select * into r from public.rooms where id = p_room for update;
  if not found then raise exception 'room not found'; end if;
  if r.host_id <> auth.uid() and not public.is_admin() then raise exception 'not allowed'; end if;
  return r;
end $$;

create or replace function public.room_start(p_room bigint) returns void
language plpgsql security definer set search_path = public as $$
declare r public.rooms;
begin
  r := public._room_host(p_room);
  if r.status = 'lobby' then update public.rooms set status = 'question', cur_idx = 0, q_started_at = now() where id = r.id; end if;
end $$;

-- Host presses Next: during a question it shows the answer now; at the answer it moves on (or finishes after the last question).
create or replace function public.room_next(p_room bigint) returns void
language plpgsql security definer set search_path = public as $$
declare r public.rooms;
begin
  r := public._room_host(p_room);
  perform public._room_tick(p_room);
  select * into r from public.rooms where id = p_room;
  if r.status = 'question' then
    update public.rooms set status = 'reveal', reveal_at = now() where id = r.id;
  elsif r.status = 'reveal' then
    if r.cur_idx + 1 >= r.n_questions then update public.rooms set status = 'finished' where id = r.id;
    else update public.rooms set status = 'question', cur_idx = cur_idx + 1, q_started_at = now() where id = r.id; end if;
  end if;
end $$;

create or replace function public.room_end(p_room bigint) returns void
language plpgsql security definer set search_path = public as $$
declare r public.rooms;
begin
  r := public._room_host(p_room);
  update public.rooms set status = 'finished' where id = r.id;
end $$;

create or replace function public.admin_delete_room(p_room bigint) returns void
language plpgsql security definer set search_path = public as $$
declare r public.rooms;
begin
  r := public._room_host(p_room);
  delete from public.rooms where id = r.id;
end $$;

-- Create a room. p_source 'bank' draws random questions from the hidden bank (p_pool); 'items' uses the questions the admin sends (public practice questions).
create or replace function public.admin_create_room(p_name text, p_pace text, p_sec int, p_n int, p_source text, p_pool text default null, p_items jsonb default null)
returns table (room_id bigint, code text)
language plpgsql security definer set search_path = public as $$
declare rid bigint; c text; tries int := 0; it jsonb; k int := 0; opts text[]; have int;
        alphabet text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  delete from public.rooms where created_at < now() - interval '2 days';
  loop
    c := ''; for i in 1..5 loop c := c || substr(alphabet, 1 + floor(random() * length(alphabet))::int, 1); end loop;
    exit when not exists (select 1 from public.rooms where rooms.code = c);
    tries := tries + 1; if tries > 30 then raise exception 'could not make a code'; end if;
  end loop;
  if p_source = 'bank' then
    select count(*) into have from public.competition_questions cq where coalesce(p_pool, '') = '' or cq.pool = p_pool;
    if have < p_n then raise exception 'not enough questions in the bank (have %)', have; end if;
  elsif p_source = 'items' then
    if p_items is null or jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items) < p_n then raise exception 'not enough questions sent'; end if;
  else raise exception 'bad source'; end if;
  insert into public.rooms (code, host_id, name, pace, seconds_per_q, n_questions) values (c, auth.uid(), trim(p_name), p_pace, p_sec, p_n) returning id into rid;
  if p_source = 'bank' then
    insert into public.room_questions (room_id, idx, q, options, answer, explain)
      select rid, (row_number() over () - 1)::int, s.q, s.options, s.answer, s.explain
      from (select cq.q, cq.options, cq.answer, cq.explain from public.competition_questions cq where coalesce(p_pool, '') = '' or cq.pool = p_pool order by random() limit p_n) s;
  else
    for it in select * from jsonb_array_elements(p_items) loop
      exit when k >= p_n;
      select array_agg(x) into opts from jsonb_array_elements_text(it->'options') as x;
      if opts is null or array_length(opts, 1) <> 4 then raise exception 'every question needs exactly 4 options'; end if;
      insert into public.room_questions (room_id, idx, q, options, answer, explain) values (rid, k, it->>'q', opts, (it->>'answer')::int, coalesce(it->>'explain', ''));
      k := k + 1;
    end loop;
  end if;
  return query select rid, c;
end $$;

revoke all on function public._room_tick(bigint), public._room_host(bigint) from public, anon, authenticated;
revoke all on function public.room_state(bigint), public.room_join(text), public.room_answer(bigint, int, int), public.room_board(bigint),
  public.room_class_board(bigint), public.room_start(bigint), public.room_next(bigint), public.room_end(bigint), public.admin_delete_room(bigint),
  public.admin_create_room(text, text, int, int, text, text, jsonb) from public, anon;
grant execute on function public.room_state(bigint), public.room_join(text), public.room_answer(bigint, int, int), public.room_board(bigint),
  public.room_class_board(bigint), public.room_start(bigint), public.room_next(bigint), public.room_end(bigint), public.admin_delete_room(bigint),
  public.admin_create_room(text, text, int, int, text, text, jsonb) to authenticated;

-- ===== Update 6 (get-ready lead-in, server clock) =====
drop function if exists public.room_state(bigint);

create or replace function public._room_tick(p_room bigint) returns void
language plpgsql security definer set search_path = public as $$
declare r public.rooms; changed boolean := true; guard int := 0;
begin
  select * into r from public.rooms where id = p_room for update;
  if not found then return; end if;
  while changed and guard < 60 loop
    changed := false; guard := guard + 1;
    if r.status = 'question' and now() >= r.q_started_at + make_interval(secs => r.seconds_per_q) then
      update public.rooms set status = 'reveal', reveal_at = r.q_started_at + make_interval(secs => r.seconds_per_q) where id = r.id returning * into r;
      changed := true;
    elsif r.status = 'reveal' and r.pace = 'auto' and now() >= r.reveal_at + interval '7 seconds' then
      if r.cur_idx + 1 >= r.n_questions then
        update public.rooms set status = 'finished' where id = r.id returning * into r;
      else
        update public.rooms set status = 'question', cur_idx = cur_idx + 1, q_started_at = r.reveal_at + interval '10 seconds' where id = r.id returning * into r;
      end if;
      changed := true;
    end if;
  end loop;
end $$;

create or replace function public.room_state(p_room bigint)
returns table (room_id bigint, name text, pace text, sec int, n int, status text, cur_idx int, q_text text, q_options text[],
               secs_left numeric, lead_left numeric, reveal_left numeric, players bigint, answered bigint, right_answer int, explain text,
               my_choice int, my_points int, my_score int, my_rank bigint, option_counts int[], is_host boolean)
language plpgsql security definer set search_path = public as $$
declare r public.rooms; me int := null; isn boolean; qrow public.room_questions; mine public.room_answers; ps public.room_players;
begin
  if auth.uid() is null then raise exception 'not allowed'; end if;
  perform public._room_tick(p_room);
  select * into r from public.rooms where id = p_room;
  if not found then raise exception 'room not found'; end if;
  isn := (r.host_id = auth.uid());
  select * into ps from public.room_players rp0 where rp0.room_id = r.id and rp0.user_id = auth.uid();
  if not isn and not found and not public.is_admin() then raise exception 'not in room'; end if;
  if r.cur_idx >= 0 then select * into qrow from public.room_questions where room_questions.room_id = r.id and idx = r.cur_idx; end if;
  select * into mine from public.room_answers where room_answers.room_id = r.id and idx = r.cur_idx and user_id = auth.uid();
  return query select r.id, r.name, r.pace, r.seconds_per_q, r.n_questions, r.status, r.cur_idx,
    case when r.status in ('question','reveal') or (r.status = 'finished' and r.cur_idx >= 0) then qrow.q end,
    case when r.status in ('question','reveal') or (r.status = 'finished' and r.cur_idx >= 0) then qrow.options end,
    case when r.status = 'question' then greatest(0, extract(epoch from (r.q_started_at + make_interval(secs => r.seconds_per_q) - now())))::numeric else 0::numeric end,
    case when r.status = 'question' then greatest(0, extract(epoch from (r.q_started_at - now())))::numeric else 0::numeric end,
    case when r.status = 'reveal' and r.pace = 'auto' then greatest(0, 7 - extract(epoch from (now() - r.reveal_at)))::numeric else 0::numeric end,
    (select count(*) from public.room_players rp where rp.room_id = r.id),
    (select count(*) from public.room_answers ra where ra.room_id = r.id and ra.idx = r.cur_idx),
    case when r.status in ('reveal','finished') then qrow.answer end,
    case when r.status in ('reveal','finished') then qrow.explain end,
    mine.choice,
    case when r.status in ('reveal','finished') then mine.points end,
    coalesce(ps.score, 0),
    case when ps.user_id is not null then 1 + (select count(*) from public.room_players rp where rp.room_id = r.id and rp.score > ps.score) end,
    case when r.status in ('reveal','finished') then (select array_agg(c order by g) from (
        select g, count(a.user_id)::int as c from generate_series(0, 3) g
        left join public.room_answers a on a.room_id = r.id and a.idx = r.cur_idx and a.choice = g group by g) s) end,
    isn;
end $$;

create or replace function public.room_answer(p_room bigint, p_idx int, p_choice int) returns void
language plpgsql security definer set search_path = public as $$
declare r public.rooms; ans int; spent bigint; ok boolean; pts int;
begin
  if auth.uid() is null then raise exception 'not allowed'; end if;
  perform public._room_tick(p_room);
  select * into r from public.rooms where id = p_room;
  if not found or r.status <> 'question' or r.cur_idx <> p_idx then return; end if;                 -- too late or stale: ignored
  if not exists (select 1 from public.room_players where room_id = p_room and user_id = auth.uid()) then raise exception 'not in room'; end if;
  if now() < r.q_started_at then return; end if;                                                    -- still in the get-ready lead-in
  if now() > r.q_started_at + make_interval(secs => r.seconds_per_q) + interval '1 second' then return; end if;
  select answer into ans from public.room_questions where room_id = p_room and idx = p_idx;
  spent := least(r.seconds_per_q * 1000, greatest(0, (extract(epoch from (now() - r.q_started_at)) * 1000)::bigint));
  ok := p_choice between 0 and 3 and p_choice = ans;
  pts := case when ok then 500 + round(500 * greatest(0, 1 - spent / (r.seconds_per_q * 1000.0)))::int else 0 end;
  insert into public.room_answers (room_id, idx, user_id, choice, correct, points, ms)
    values (p_room, p_idx, auth.uid(), p_choice, ok, pts, spent) on conflict do nothing;       -- the first answer counts
  if found then update public.room_players set score = score + pts where room_id = p_room and user_id = auth.uid(); end if;
end $$;

create or replace function public.room_start(p_room bigint) returns void
language plpgsql security definer set search_path = public as $$
declare r public.rooms;
begin
  r := public._room_host(p_room);
  if r.status = 'lobby' then update public.rooms set status = 'question', cur_idx = 0, q_started_at = now() + interval '3 seconds' where id = r.id; end if;
end $$;

create or replace function public.room_next(p_room bigint) returns void
language plpgsql security definer set search_path = public as $$
declare r public.rooms;
begin
  r := public._room_host(p_room);
  perform public._room_tick(p_room);
  select * into r from public.rooms where id = p_room;
  if r.status = 'question' then
    update public.rooms set status = 'reveal', reveal_at = greatest(now(), r.q_started_at) where id = r.id;
  elsif r.status = 'reveal' then
    if r.cur_idx + 1 >= r.n_questions then update public.rooms set status = 'finished' where id = r.id;
    else update public.rooms set status = 'question', cur_idx = cur_idx + 1, q_started_at = now() + interval '3 seconds' where id = r.id; end if;
  end if;
end $$;

revoke all on function public.room_state(bigint), public.room_answer(bigint, int, int), public.room_start(bigint), public.room_next(bigint) from public, anon;
grant execute on function public.room_state(bigint), public.room_answer(bigint, int, int), public.room_start(bigint), public.room_next(bigint) to authenticated;
revoke all on function public._room_tick(bigint) from public, anon, authenticated;

-- Lets the site tell a phone whose date or time is wrong (which makes sign-in fail straight away).
create or replace function public.server_time() returns timestamptz language sql stable as $$ select now() $$;
grant execute on function public.server_time() to anon, authenticated;

-- ===== Update 7 (feedback box) =====
-- DxDrill update 7: a feedback box. Students send a message; only the admin can read them. Needs updates 1 to 6. Safe to run again.

create table if not exists public.feedback (
  id         bigint generated always as identity primary key,
  user_id    uuid not null references auth.users(id) on delete cascade,
  page       text not null default '',
  message    text not null check (char_length(message) between 5 and 1000),
  created_at timestamptz not null default now()
);
alter table public.feedback enable row level security;
revoke all on public.feedback from anon, authenticated;            -- only the functions below touch it

create or replace function public.send_feedback(p_message text, p_page text default '') returns void
language plpgsql security definer set search_path = public as $$
declare m text := trim(coalesce(p_message, ''));
begin
  if auth.uid() is null then raise exception 'not allowed'; end if;
  if char_length(m) < 5 then raise exception 'message too short'; end if;
  if char_length(m) > 1000 then raise exception 'message too long'; end if;
  if (select count(*) from public.feedback where user_id = auth.uid() and created_at > now() - interval '1 day') >= 5 then raise exception 'too many today'; end if;
  insert into public.feedback (user_id, page, message) values (auth.uid(), left(coalesce(p_page, ''), 40), m);
end $$;

create or replace function public.admin_feedback(p_limit int default 100)
returns table (id bigint, created_at timestamptz, display_name text, class_id text, page text, message text)
language plpgsql security definer stable set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  return query select f.id, f.created_at, p.display_name, p.class_id, f.page, f.message
    from public.feedback f left join public.profiles p on p.id = f.user_id order by f.created_at desc limit least(greatest(p_limit, 1), 300);
end $$;

create or replace function public.admin_delete_feedback(p_id bigint) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  delete from public.feedback where id = p_id;
end $$;

revoke all on function public.send_feedback(text, text), public.admin_feedback(int), public.admin_delete_feedback(bigint) from public, anon;
grant execute on function public.send_feedback(text, text), public.admin_feedback(int), public.admin_delete_feedback(bigint) to authenticated;

-- ===== Update 8 (debates) =====
-- DxDrill update 8: debates. A claim, students take a side with an optional short reason, and react to each other's reasons.
-- Needs updates 1 to 7. Safe to run again.

create table if not exists public.debates (
  id         bigint generated always as identity primary key,
  claim      text not null check (char_length(claim) between 5 and 200),
  context    text not null default '' check (char_length(context) <= 600),
  closed     boolean not null default false,
  created_at timestamptz not null default now()
);
create table if not exists public.debate_takes (
  id         bigint generated always as identity primary key,
  debate_id  bigint not null references public.debates(id) on delete cascade,
  user_id    uuid not null references auth.users(id) on delete cascade,
  side       text not null check (side in ('agree','disagree')),
  reason     text check (reason is null or char_length(reason) between 1 and 300),
  hidden     boolean not null default false,
  created_at timestamptz not null default now(),
  unique (debate_id, user_id)
);
create table if not exists public.debate_reactions (
  take_id bigint not null references public.debate_takes(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  kind    text not null check (kind in ('good','new','unsure')),
  primary key (take_id, user_id)
);
create table if not exists public.debate_suggestions (
  id         bigint generated always as identity primary key,
  user_id    uuid not null references auth.users(id) on delete cascade,
  topic      text not null check (char_length(topic) between 5 and 200),
  created_at timestamptz not null default now()
);
alter table public.debates            enable row level security;
alter table public.debate_takes       enable row level security;
alter table public.debate_reactions   enable row level security;
alter table public.debate_suggestions enable row level security;
revoke all on public.debates, public.debate_takes, public.debate_reactions, public.debate_suggestions from anon, authenticated;

create or replace function public.debate_list()
returns table (id bigint, claim text, closed boolean, created_at timestamptz, takes bigint, my_side text)
language plpgsql security definer stable set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'not allowed'; end if;
  return query select d.id, d.claim, d.closed, d.created_at,
      (select count(*) from public.debate_takes t where t.debate_id = d.id),
      (select t.side from public.debate_takes t where t.debate_id = d.id and t.user_id = auth.uid())
    from public.debates d order by d.closed, d.created_at desc limit 100;
end $$;

-- The split between sides stays hidden until you have taken a side yourself (or it is closed, or you are the admin).
create or replace function public.debate_info(p_id bigint)
returns table (id bigint, claim text, context text, closed boolean, my_side text, my_reason text, n_agree bigint, n_disagree bigint)
language plpgsql security definer stable set search_path = public as $$
declare d public.debates; mine public.debate_takes; see boolean;
begin
  if auth.uid() is null then raise exception 'not allowed'; end if;
  select * into d from public.debates where debates.id = p_id;
  if not found then raise exception 'not found'; end if;
  select * into mine from public.debate_takes t where t.debate_id = p_id and t.user_id = auth.uid();
  see := found or d.closed or public.is_admin();
  return query select d.id, d.claim, d.context, d.closed, mine.side, mine.reason,
    case when see then (select count(*) from public.debate_takes t where t.debate_id = p_id and t.side = 'agree') end,
    case when see then (select count(*) from public.debate_takes t where t.debate_id = p_id and t.side = 'disagree') end;
end $$;

create or replace function public.debate_takes(p_id bigint, p_side text default null, p_limit int default 40)
returns table (id bigint, display_name text, class_id text, side text, reason text, hidden boolean, created_at timestamptz,
               good bigint, new_to_me bigint, unsure bigint, my_reaction text, mine boolean)
language plpgsql security definer stable set search_path = public as $$
declare d public.debates;
begin
  if auth.uid() is null then raise exception 'not allowed'; end if;
  select * into d from public.debates where debates.id = p_id;
  if not found then raise exception 'not found'; end if;
  if not (d.closed or public.is_admin() or exists (select 1 from public.debate_takes t where t.debate_id = p_id and t.user_id = auth.uid())) then raise exception 'take a side first'; end if;
  return query
    select t.id, p.display_name, p.class_id, t.side, t.reason, t.hidden, t.created_at,
      (select count(*) from public.debate_reactions r where r.take_id = t.id and r.kind = 'good'),
      (select count(*) from public.debate_reactions r where r.take_id = t.id and r.kind = 'new'),
      (select count(*) from public.debate_reactions r where r.take_id = t.id and r.kind = 'unsure'),
      (select r.kind from public.debate_reactions r where r.take_id = t.id and r.user_id = auth.uid()),
      (t.user_id = auth.uid())
    from public.debate_takes t join public.profiles p on p.id = t.user_id
    where t.debate_id = p_id and t.reason is not null and (p_side is null or t.side = p_side) and (not t.hidden or public.is_admin())
    order by (select count(*) from public.debate_reactions r where r.take_id = t.id) desc, t.created_at desc
    limit least(greatest(p_limit, 1), 100);
end $$;

create or replace function public.debate_take(p_id bigint, p_side text, p_reason text default null) returns void
language plpgsql security definer set search_path = public as $$
declare d public.debates; r text := nullif(trim(coalesce(p_reason, '')), '');
begin
  if auth.uid() is null then raise exception 'not allowed'; end if;
  select * into d from public.debates where debates.id = p_id;
  if not found then raise exception 'not found'; end if;
  if d.closed then raise exception 'debate closed'; end if;
  if p_side not in ('agree','disagree') then raise exception 'bad side'; end if;
  if r is not null and char_length(r) > 300 then raise exception 'reason too long'; end if;
  insert into public.debate_takes (debate_id, user_id, side, reason) values (p_id, auth.uid(), p_side, r)
    on conflict (debate_id, user_id) do update set side = excluded.side, reason = excluded.reason, hidden = false;
end $$;

-- One reaction per person per reason. p_kind null removes yours. Not on your own reason.
create or replace function public.debate_react(p_take bigint, p_kind text) returns void
language plpgsql security definer set search_path = public as $$
declare t public.debate_takes; d public.debates;
begin
  if auth.uid() is null then raise exception 'not allowed'; end if;
  select * into t from public.debate_takes where id = p_take;
  if not found then raise exception 'not found'; end if;
  select * into d from public.debates where debates.id = t.debate_id;
  if d.closed then raise exception 'debate closed'; end if;
  if t.user_id = auth.uid() then raise exception 'not your own'; end if;
  if not exists (select 1 from public.debate_takes x where x.debate_id = t.debate_id and x.user_id = auth.uid()) then raise exception 'take a side first'; end if;
  if p_kind is null then delete from public.debate_reactions where take_id = p_take and user_id = auth.uid();
  else
    if p_kind not in ('good','new','unsure') then raise exception 'bad kind'; end if;
    insert into public.debate_reactions (take_id, user_id, kind) values (p_take, auth.uid(), p_kind)
      on conflict (take_id, user_id) do update set kind = excluded.kind;
  end if;
end $$;

create or replace function public.debate_suggest(p_topic text) returns void
language plpgsql security definer set search_path = public as $$
declare m text := trim(coalesce(p_topic, ''));
begin
  if auth.uid() is null then raise exception 'not allowed'; end if;
  if char_length(m) < 5 then raise exception 'too short'; end if;
  if char_length(m) > 200 then raise exception 'too long'; end if;
  if (select count(*) from public.debate_suggestions where user_id = auth.uid() and created_at > now() - interval '1 day') >= 5 then raise exception 'too many today'; end if;
  insert into public.debate_suggestions (user_id, topic) values (auth.uid(), m);
end $$;

create or replace function public.admin_debate_suggestions()
returns table (id bigint, created_at timestamptz, display_name text, topic text)
language plpgsql security definer stable set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  return query select s.id, s.created_at, p.display_name, s.topic from public.debate_suggestions s left join public.profiles p on p.id = s.user_id order by s.created_at desc limit 100;
end $$;

create or replace function public.admin_delete_debate_suggestion(p_id bigint) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  delete from public.debate_suggestions where id = p_id;
end $$;

create or replace function public.admin_create_debate(p_claim text, p_context text default '') returns bigint
language plpgsql security definer set search_path = public as $$
declare rid bigint;
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  insert into public.debates (claim, context) values (trim(p_claim), trim(coalesce(p_context, ''))) returning id into rid;
  return rid;
end $$;

create or replace function public.admin_set_debate_closed(p_id bigint, p_closed boolean) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  update public.debates set closed = p_closed where id = p_id;
end $$;

create or replace function public.admin_delete_debate(p_id bigint) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  delete from public.debates where id = p_id;
end $$;

create or replace function public.admin_hide_take(p_take bigint, p_hide boolean) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  update public.debate_takes set hidden = p_hide where id = p_take;
end $$;

revoke all on function public.debate_list(), public.debate_info(bigint), public.debate_takes(bigint, text, int), public.debate_take(bigint, text, text),
  public.debate_react(bigint, text), public.debate_suggest(text), public.admin_debate_suggestions(), public.admin_delete_debate_suggestion(bigint),
  public.admin_create_debate(text, text), public.admin_set_debate_closed(bigint, boolean), public.admin_delete_debate(bigint), public.admin_hide_take(bigint, boolean) from public, anon;
grant execute on function public.debate_list(), public.debate_info(bigint), public.debate_takes(bigint, text, int), public.debate_take(bigint, text, text),
  public.debate_react(bigint, text), public.debate_suggest(text), public.admin_debate_suggestions(), public.admin_delete_debate_suggestion(bigint),
  public.admin_create_debate(text, text), public.admin_set_debate_closed(bigint, boolean), public.admin_delete_debate(bigint), public.admin_hide_take(bigint, boolean) to authenticated;

-- ===== Update 9 (feature switches) =====
-- DxDrill update 9: feature switches. The admin shows or hides features from students without uploading anything.
-- Needs updates 1 to 8. Safe to run again (it never resets a switch you have already set).

create table if not exists public.site_features (
  key        text primary key,
  enabled    boolean not null default false,
  updated_at timestamptz not null default now()
);
alter table public.site_features enable row level security;
revoke all on public.site_features from anon, authenticated;

insert into public.site_features (key, enabled) values
  ('cards', true), ('polls', true), ('competitions', true), ('live', true), ('debates', false)
on conflict (key) do nothing;

create or replace function public.site_features() returns table (key text, enabled boolean)
language sql security definer stable set search_path = public as $$ select f.key, f.enabled from public.site_features f $$;

create or replace function public.admin_set_feature(p_key text, p_on boolean) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  insert into public.site_features (key, enabled, updated_at) values (p_key, p_on, now())
    on conflict (key) do update set enabled = excluded.enabled, updated_at = now();
end $$;

revoke all on function public.site_features(), public.admin_set_feature(text, boolean) from public, anon, authenticated;
grant execute on function public.site_features() to anon, authenticated;
grant execute on function public.admin_set_feature(text, boolean) to authenticated;

-- ===== Update 10 (practice with friends) =====
-- DxDrill update 10: practice with friends. Any signed-in student can host a small room (public questions only), with limits.
-- Needs updates 1 to 9. Safe to run again.

alter table public.rooms add column if not exists kind text not null default 'admin' check (kind in ('admin','friends'));
alter table public.rooms add column if not exists max_players int not null default 150 check (max_players between 2 and 150);

create table if not exists public.site_settings (
  key text primary key,
  val int not null
);
alter table public.site_settings enable row level security;
revoke all on public.site_settings from anon, authenticated;
insert into public.site_settings (key, val) values ('friend_max_players', 30), ('friend_active_rooms', 20), ('friend_rooms_per_day', 3)
  on conflict (key) do nothing;
insert into public.site_features (key, enabled) values ('friends', false) on conflict (key) do nothing;

create or replace function public.admin_site_settings() returns table (key text, val int)
language plpgsql security definer stable set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  return query select s.key, s.val from public.site_settings s order by s.key;
end $$;
create or replace function public.admin_set_setting(p_key text, p_val int) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  if p_key not in ('friend_max_players','friend_active_rooms','friend_rooms_per_day') then raise exception 'unknown setting'; end if;
  update public.site_settings set val = greatest(1, least(coalesce(p_val, 1), case when p_key = 'friend_max_players' then 150 else 500 end)) where key = p_key;
end $$;

-- A student starts a room. Limits: one open room each, a few per day, a cap on rooms in play at once, a cap on players per room.
create or replace function public.friend_create_room(p_name text, p_pace text, p_sec int, p_n int, p_items jsonb)
returns table (room_id bigint, code text)
language plpgsql security definer set search_path = public as $$
declare rid bigint; c text; tries int := 0; it jsonb; k int := 0; opts text[]; q text;
        alphabet text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; on_ boolean; mx int; act int; perday int;
begin
  if auth.uid() is null then raise exception 'not allowed'; end if;
  select enabled into on_ from public.site_features where key = 'friends';
  if not coalesce(on_, false) and not public.is_admin() then raise exception 'not open yet'; end if;
  if p_pace not in ('host','auto') then raise exception 'bad pace'; end if;
  if p_n < 3 or p_n > 20 then raise exception 'bad count'; end if;
  if p_sec < 10 or p_sec > 60 then raise exception 'bad seconds'; end if;
  if char_length(trim(coalesce(p_name, ''))) < 2 or char_length(trim(p_name)) > 60 then raise exception 'bad name'; end if;
  if p_items is null or jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items) < p_n or jsonb_array_length(p_items) > 50 then raise exception 'not enough questions sent'; end if;
  delete from public.rooms where created_at < now() - interval '2 days';
  if exists (select 1 from public.rooms where host_id = auth.uid() and status <> 'finished' and created_at > now() - interval '3 hours') then raise exception 'you have a room open'; end if;
  select val into perday from public.site_settings where key = 'friend_rooms_per_day';
  if (select count(*) from public.rooms where host_id = auth.uid() and kind = 'friends' and created_at > now() - interval '1 day') >= coalesce(perday, 3) then raise exception 'too many rooms today'; end if;
  select val into act from public.site_settings where key = 'friend_active_rooms';
  if (select count(*) from public.rooms where kind = 'friends' and status <> 'finished' and created_at > now() - interval '2 hours') >= coalesce(act, 20) then raise exception 'busy right now'; end if;
  select val into mx from public.site_settings where key = 'friend_max_players';
  loop
    c := ''; for i in 1..5 loop c := c || substr(alphabet, 1 + floor(random() * length(alphabet))::int, 1); end loop;
    exit when not exists (select 1 from public.rooms where rooms.code = c);
    tries := tries + 1; if tries > 30 then raise exception 'could not make a code'; end if;
  end loop;
  insert into public.rooms (code, host_id, name, pace, seconds_per_q, n_questions, kind, max_players)
    values (c, auth.uid(), trim(p_name), p_pace, p_sec, p_n, 'friends', greatest(2, coalesce(mx, 30))) returning id into rid;
  for it in select * from jsonb_array_elements(p_items) loop
    exit when k >= p_n;
    q := it->>'q';
    if q is null or char_length(q) > 600 then raise exception 'bad question'; end if;
    select array_agg(x) into opts from jsonb_array_elements_text(it->'options') as x;
    if opts is null or array_length(opts, 1) <> 4 then raise exception 'every question needs exactly 4 options'; end if;
    if exists (select 1 from unnest(opts) o where char_length(o) > 250) then raise exception 'bad question'; end if;
    if coalesce((it->>'answer')::int, -1) not between 0 and 3 then raise exception 'bad question'; end if;
    insert into public.room_questions (room_id, idx, q, options, answer, explain) values (rid, k, q, opts, (it->>'answer')::int, left(coalesce(it->>'explain', ''), 600));
    k := k + 1;
  end loop;
  insert into public.room_players (room_id, user_id) values (rid, auth.uid());   -- the host plays too
  return query select rid, c;
end $$;

drop function if exists public.room_state(bigint);

create or replace function public.room_state(p_room bigint)
returns table (room_id bigint, kind text, max_players int, name text, pace text, sec int, n int, status text, cur_idx int, q_text text, q_options text[],
               secs_left numeric, lead_left numeric, reveal_left numeric, players bigint, answered bigint, right_answer int, explain text,
               my_choice int, my_points int, my_score int, my_rank bigint, option_counts int[], is_host boolean)
language plpgsql security definer set search_path = public as $$
declare r public.rooms; me int := null; isn boolean; qrow public.room_questions; mine public.room_answers; ps public.room_players;
begin
  if auth.uid() is null then raise exception 'not allowed'; end if;
  perform public._room_tick(p_room);
  select * into r from public.rooms where id = p_room;
  if not found then raise exception 'room not found'; end if;
  isn := (r.host_id = auth.uid());
  select * into ps from public.room_players rp0 where rp0.room_id = r.id and rp0.user_id = auth.uid();
  if not isn and not found and not public.is_admin() then raise exception 'not in room'; end if;
  if r.cur_idx >= 0 then select * into qrow from public.room_questions where room_questions.room_id = r.id and idx = r.cur_idx; end if;
  select * into mine from public.room_answers where room_answers.room_id = r.id and idx = r.cur_idx and user_id = auth.uid();
  return query select r.id, r.kind, r.max_players, r.name, r.pace, r.seconds_per_q, r.n_questions, r.status, r.cur_idx,
    case when r.status in ('question','reveal') or (r.status = 'finished' and r.cur_idx >= 0) then qrow.q end,
    case when r.status in ('question','reveal') or (r.status = 'finished' and r.cur_idx >= 0) then qrow.options end,
    case when r.status = 'question' then greatest(0, extract(epoch from (r.q_started_at + make_interval(secs => r.seconds_per_q) - now())))::numeric else 0::numeric end,
    case when r.status = 'question' then greatest(0, extract(epoch from (r.q_started_at - now())))::numeric else 0::numeric end,
    case when r.status = 'reveal' and r.pace = 'auto' then greatest(0, 7 - extract(epoch from (now() - r.reveal_at)))::numeric else 0::numeric end,
    (select count(*) from public.room_players rp where rp.room_id = r.id),
    (select count(*) from public.room_answers ra where ra.room_id = r.id and ra.idx = r.cur_idx),
    case when r.status in ('reveal','finished') then qrow.answer end,
    case when r.status in ('reveal','finished') then qrow.explain end,
    mine.choice,
    case when r.status in ('reveal','finished') then mine.points end,
    coalesce(ps.score, 0),
    case when ps.user_id is not null then 1 + (select count(*) from public.room_players rp where rp.room_id = r.id and rp.score > ps.score) end,
    case when r.status in ('reveal','finished') then (select array_agg(c order by g) from (
        select g, count(a.user_id)::int as c from generate_series(0, 3) g
        left join public.room_answers a on a.room_id = r.id and a.idx = r.cur_idx and a.choice = g group by g) s) end,
    isn;
end $$;

create or replace function public.room_join(p_code text)
returns table (room_id bigint)
language plpgsql security definer set search_path = public as $$
declare r public.rooms;
begin
  if auth.uid() is null then raise exception 'not allowed'; end if;
  select * into r from public.rooms where code = upper(trim(p_code));
  if not found then raise exception 'room not found'; end if;
  if r.status = 'finished' then raise exception 'room finished'; end if;
  if not exists (select 1 from public.room_players where room_players.room_id = r.id and user_id = auth.uid())
     and (select count(*) from public.room_players where room_players.room_id = r.id) >= r.max_players then raise exception 'room full'; end if;
  insert into public.room_players (room_id, user_id) values (r.id, auth.uid()) on conflict do nothing;
  return query select r.id;
end $$;

create or replace function public.room_start(p_room bigint) returns void
language plpgsql security definer set search_path = public as $$
declare r public.rooms;
begin
  r := public._room_host(p_room);
  if r.kind = 'friends' and (select count(*) from public.room_players where room_id = r.id) < 2 then raise exception 'need a friend'; end if;
  if r.status = 'lobby' then update public.rooms set status = 'question', cur_idx = 0, q_started_at = now() + interval '3 seconds' where id = r.id; end if;
end $$;

revoke all on function public.room_state(bigint), public.room_join(text), public.room_start(bigint), public.friend_create_room(text, text, int, int, jsonb),
  public.admin_site_settings(), public.admin_set_setting(text, int) from public, anon;
grant execute on function public.room_state(bigint), public.room_join(text), public.room_start(bigint), public.friend_create_room(text, text, int, int, jsonb),
  public.admin_site_settings(), public.admin_set_setting(text, int) to authenticated;

-- ===== update 11: team rooms =====
-- DxDrill update 11: team rooms with a quizmaster. Players pick a team on their phone; quiz rounds score per team (average per player),
-- and describe-it rounds give one describer per team a term and forbidden words; the quizmaster can void a team's tap.
-- Needs updates 1 to 10. Safe to run again.

alter table public.rooms drop constraint if exists rooms_kind_check;
alter table public.rooms add constraint rooms_kind_check check (kind in ('admin','friends','team'));
alter table public.rooms add column if not exists n_teams int not null default 0 check (n_teams between 0 and 6);
alter table public.room_players add column if not exists team int;
alter table public.room_questions add column if not exists kind text not null default 'mcq' check (kind in ('mcq','describe'));
alter table public.room_questions add column if not exists extra jsonb;   -- describe rounds: one term (with forbidden words) per team
alter table public.room_questions drop constraint if exists room_questions_options_check;
alter table public.room_questions add constraint room_questions_options_check check (kind = 'describe' or array_length(options, 1) = 4);

create table if not exists public.room_team_points (
  room_id bigint not null references public.rooms(id) on delete cascade,
  idx     int not null,
  team    int not null,
  by_user uuid not null,
  points  int not null,
  primary key (room_id, idx, team)
);
alter table public.room_team_points enable row level security;
revoke all on public.room_team_points from anon, authenticated;

create or replace function public._team_name(p_team int) returns text language sql immutable as $$
  select (array['Red','Blue','Green','Orange','Purple','Teal'])[p_team] $$;

-- Who describes for a team in this question: members take turns in join order.
create or replace function public._describer(p_room bigint, p_team int, p_idx int) returns uuid
language sql stable security definer set search_path = public as $$
  select t.user_id from (
    select user_id, row_number() over (order by joined_at, user_id) as rn, count(*) over () as cnt
    from public.room_players where room_id = p_room and team = p_team) t
  where t.rn = 1 + ((select count(*) from public.room_questions q where q.room_id = p_room and q.kind = 'describe' and q.idx < p_idx) % greatest(t.cnt, 1)) $$;

create or replace function public.room_set_team(p_room bigint, p_team int) returns void
language plpgsql security definer set search_path = public as $$
declare r public.rooms;
begin
  if auth.uid() is null then raise exception 'not allowed'; end if;
  select * into r from public.rooms where id = p_room;
  if not found then raise exception 'room not found'; end if;
  if r.kind <> 'team' or r.status <> 'lobby' then raise exception 'cannot change team now'; end if;
  if p_team < 1 or p_team > r.n_teams then raise exception 'bad team'; end if;
  update public.room_players set team = p_team where room_id = p_room and user_id = auth.uid();
  if not found then raise exception 'not in room'; end if;
end $$;

create or replace function public.room_start(p_room bigint) returns void
language plpgsql security definer set search_path = public as $$
declare r public.rooms; pl record;
begin
  r := public._room_host(p_room);
  if r.kind = 'friends' and (select count(*) from public.room_players where room_id = r.id) < 2 then raise exception 'need a friend'; end if;
  if r.kind = 'team' and r.status = 'lobby' then   -- anyone who did not pick joins the smallest team
    for pl in select user_id from public.room_players where room_id = r.id and team is null order by joined_at loop
      update public.room_players set team = (select g from generate_series(1, r.n_teams) g
        order by (select count(*) from public.room_players x where x.room_id = r.id and x.team = g), g limit 1)
        where room_id = r.id and user_id = pl.user_id;
    end loop;
  end if;
  if r.status = 'lobby' then update public.rooms set status = 'question', cur_idx = 0, q_started_at = now() + interval '3 seconds' where id = r.id; end if;
end $$;

drop function if exists public.room_state(bigint);
create or replace function public.room_state(p_room bigint)
returns table (room_id bigint, kind text, max_players int, name text, pace text, sec int, n int, status text, cur_idx int, q_text text, q_options text[],
               secs_left numeric, lead_left numeric, reveal_left numeric, players bigint, answered bigint, right_answer int, explain text,
               my_choice int, my_points int, my_score int, my_rank bigint, option_counts int[], is_host boolean,
               q_kind text, n_teams int, my_team int, role text, team_counts int[], describers jsonb)
language plpgsql security definer set search_path = public as $$
declare r public.rooms; isn boolean; qrow public.room_questions; mine public.room_answers; ps public.room_players; des uuid; vis boolean; rl text := null;
begin
  if auth.uid() is null then raise exception 'not allowed'; end if;
  perform public._room_tick(p_room);
  select * into r from public.rooms where id = p_room;
  if not found then raise exception 'room not found'; end if;
  isn := (r.host_id = auth.uid());
  select * into ps from public.room_players rp0 where rp0.room_id = r.id and rp0.user_id = auth.uid();
  if not isn and not found and not public.is_admin() then raise exception 'not in room'; end if;
  if r.cur_idx >= 0 then select * into qrow from public.room_questions where room_questions.room_id = r.id and idx = r.cur_idx; end if;
  select * into mine from public.room_answers where room_answers.room_id = r.id and idx = r.cur_idx and user_id = auth.uid();
  vis := r.status in ('question','reveal') or (r.status = 'finished' and r.cur_idx >= 0);
  if r.status = 'question' and qrow.kind = 'describe' and ps.team is not null then
    des := public._describer(r.id, ps.team, r.cur_idx); rl := case when des = auth.uid() then 'describer' else 'guesser' end;
  end if;
  return query select r.id, r.kind, r.max_players, r.name, r.pace, r.seconds_per_q, r.n_questions, r.status, r.cur_idx,
    case when not vis then null
         when qrow.kind = 'describe' and r.status = 'question' and not isn and rl is distinct from 'describer' then 'Describe round: ' || coalesce((select p.display_name from public.profiles p where p.id = des), 'your teammate') || ' describes a term for your team. Guess it out loud!'
         when qrow.kind = 'describe' and r.status = 'question' and not isn then qrow.extra->(ps.team - 1)->>'term'
         else qrow.q end,
    case when not vis then null
         when qrow.kind = 'describe' and r.status = 'question' and not isn and rl is distinct from 'describer' then null
         when qrow.kind = 'describe' and r.status = 'question' and not isn then (select coalesce(array_agg(x), '{}') from jsonb_array_elements_text(coalesce(qrow.extra->(ps.team - 1)->'forbidden', '[]'::jsonb)) x)
         else qrow.options end,
    case when r.status = 'question' then greatest(0, extract(epoch from (r.q_started_at + make_interval(secs => r.seconds_per_q) - now())))::numeric else 0::numeric end,
    case when r.status = 'question' then greatest(0, extract(epoch from (r.q_started_at - now())))::numeric else 0::numeric end,
    case when r.status = 'reveal' and r.pace = 'auto' then greatest(0, 7 - extract(epoch from (now() - r.reveal_at)))::numeric else 0::numeric end,
    (select count(*) from public.room_players rp where rp.room_id = r.id),
    case when qrow.kind = 'describe' then (select count(*) from public.room_team_points tp where tp.room_id = r.id and tp.idx = r.cur_idx and tp.points > 0)
         else (select count(*) from public.room_answers ra where ra.room_id = r.id and ra.idx = r.cur_idx) end,
    case when r.status in ('reveal','finished') and qrow.kind = 'mcq' then qrow.answer end,
    case when r.status in ('reveal','finished') then qrow.explain end,
    mine.choice,
    case when r.status in ('reveal','finished') then
      case when qrow.kind = 'describe' then (select tp.points from public.room_team_points tp where tp.room_id = r.id and tp.idx = r.cur_idx and tp.team = ps.team) else mine.points end end,
    coalesce(ps.score, 0),
    case when ps.user_id is not null then 1 + (select count(*) from public.room_players rp where rp.room_id = r.id and rp.score > ps.score) end,
    case when r.status in ('reveal','finished') and qrow.kind = 'mcq' then (select array_agg(c order by g) from (
        select g, count(a.user_id)::int as c from generate_series(0, 3) g
        left join public.room_answers a on a.room_id = r.id and a.idx = r.cur_idx and a.choice = g group by g) s) end,
    isn,
    case when vis then qrow.kind else null end, r.n_teams, ps.team, rl,
    case when r.n_teams > 0 then (select array_agg(c order by g) from (
        select g, count(x.user_id)::int as c from generate_series(1, r.n_teams) g left join public.room_players x on x.room_id = r.id and x.team = g group by g) s) end,
    case when (isn or public.is_admin()) and r.status = 'question' and qrow.kind = 'describe' then
      (select jsonb_agg(jsonb_build_object('team', g, 'name', public._team_name(g),
          'describer', (select p.display_name from public.profiles p where p.id = public._describer(r.id, g, r.cur_idx)),
          'done', exists (select 1 from public.room_team_points tp where tp.room_id = r.id and tp.idx = r.cur_idx and tp.team = g and tp.points > 0)) order by g)
       from generate_series(1, r.n_teams) g) end;
end $$;

-- The describer taps "My team got it": the team scores, faster is better.
create or replace function public.room_describe_done(p_room bigint, p_idx int) returns void
language plpgsql security definer set search_path = public as $$
declare r public.rooms; ps public.room_players; q public.room_questions; spent bigint; pts int;
begin
  if auth.uid() is null then raise exception 'not allowed'; end if;
  perform public._room_tick(p_room);
  select * into r from public.rooms where id = p_room;
  if not found or r.status <> 'question' or r.cur_idx <> p_idx then return; end if;
  if now() < r.q_started_at or now() > r.q_started_at + make_interval(secs => r.seconds_per_q) + interval '1 second' then return; end if;
  select * into ps from public.room_players where room_id = p_room and user_id = auth.uid();
  if not found or ps.team is null then raise exception 'not in room'; end if;
  select * into q from public.room_questions where room_id = p_room and idx = p_idx;
  if q.kind <> 'describe' then return; end if;
  if public._describer(p_room, ps.team, p_idx) is distinct from auth.uid() then raise exception 'not your turn to describe'; end if;
  spent := least(r.seconds_per_q * 1000, greatest(0, (extract(epoch from (now() - r.q_started_at)) * 1000)::bigint));
  pts := 500 + round(500 * greatest(0, 1 - spent / (r.seconds_per_q * 1000.0)))::int;
  insert into public.room_team_points (room_id, idx, team, by_user, points) values (p_room, p_idx, ps.team, auth.uid(), pts) on conflict do nothing;
  if found then update public.room_players set score = score + pts where room_id = p_room and user_id = auth.uid(); end if;
end $$;

-- The quizmaster can cancel a team's tap (for example if the describer said a forbidden word).
create or replace function public.room_void_team(p_room bigint, p_idx int, p_team int) returns void
language plpgsql security definer set search_path = public as $$
declare r public.rooms; tp public.room_team_points;
begin
  r := public._room_host(p_room);
  select * into tp from public.room_team_points where room_id = p_room and idx = p_idx and team = p_team;
  if found and tp.points > 0 then
    update public.room_players set score = greatest(0, score - tp.points) where room_id = p_room and user_id = tp.by_user;
    update public.room_team_points set points = 0 where room_id = p_room and idx = p_idx and team = p_team;
  end if;
end $$;

create or replace function public.room_team_board(p_room bigint)
returns table (team int, name text, players bigint, quiz_pts numeric, describe_pts bigint, total numeric)
language plpgsql security definer stable set search_path = public as $$
declare r public.rooms;
begin
  if auth.uid() is null then raise exception 'not allowed'; end if;
  select * into r from public.rooms where id = p_room;
  if not found then raise exception 'room not found'; end if;
  if not (r.host_id = auth.uid() or public.is_admin() or (r.status in ('reveal','finished') and exists (select 1 from public.room_players where room_id = p_room and user_id = auth.uid()))) then raise exception 'not allowed'; end if;
  return query
    select g, public._team_name(g), c.n,
      round(coalesce((select sum(a.points) from public.room_answers a join public.room_players p on p.room_id = a.room_id and p.user_id = a.user_id where a.room_id = p_room and p.team = g), 0)::numeric / greatest(c.n, 1), 0),
      coalesce((select sum(tp.points) from public.room_team_points tp where tp.room_id = p_room and tp.team = g), 0)::bigint,
      round(coalesce((select sum(a.points) from public.room_answers a join public.room_players p on p.room_id = a.room_id and p.user_id = a.user_id where a.room_id = p_room and p.team = g), 0)::numeric / greatest(c.n, 1), 0)
        + coalesce((select sum(tp.points) from public.room_team_points tp where tp.room_id = p_room and tp.team = g), 0)
    from generate_series(1, greatest(r.n_teams, 1)) g
    cross join lateral (select count(*) as n from public.room_players x where x.room_id = p_room and x.team = g) c
    where r.n_teams > 0 order by 6 desc, 1;
end $$;

-- Create a team room. Quiz questions come from the hidden bank or from items the admin sends; describe terms are sent as items (term + forbidden words).
create or replace function public.admin_create_team_room(p_name text, p_pace text, p_sec int, p_teams int, p_source text, p_pool text, p_n_quiz int, p_items jsonb, p_terms jsonb)
returns table (room_id bigint, code text)
language plpgsql security definer set search_path = public as $$
declare rid bigint; c text; tries int := 0; it jsonb; k int := 0; opts text[]; have int; nd int := coalesce(jsonb_array_length(p_terms), 0) / greatest(p_teams, 1); qi int := 0; di int := 0; every int;
        alphabet text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; quiz jsonb[] := '{}'; trm jsonb[] := '{}'; row_ record; extra jsonb; label text; t int;
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  if p_teams < 2 or p_teams > 6 then raise exception 'bad teams'; end if;
  if p_n_quiz < 1 or p_n_quiz + nd > 50 then raise exception 'bad count'; end if;
  delete from public.rooms where created_at < now() - interval '2 days';
  loop
    c := ''; for i in 1..5 loop c := c || substr(alphabet, 1 + floor(random() * length(alphabet))::int, 1); end loop;
    exit when not exists (select 1 from public.rooms where rooms.code = c);
    tries := tries + 1; if tries > 30 then raise exception 'could not make a code'; end if;
  end loop;
  if p_source = 'bank' then
    select count(*) into have from public.competition_questions cq where coalesce(p_pool, '') = '' or cq.pool = p_pool;
    if have < p_n_quiz then raise exception 'not enough questions in the bank (have %)', have; end if;
    for row_ in select cq.q, cq.options, cq.answer, cq.explain from public.competition_questions cq where coalesce(p_pool, '') = '' or cq.pool = p_pool order by random() limit p_n_quiz loop
      quiz := quiz || jsonb_build_object('q', row_.q, 'options', to_jsonb(row_.options), 'answer', row_.answer, 'explain', row_.explain);
    end loop;
  else
    if p_items is null or jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items) < p_n_quiz then raise exception 'not enough questions sent'; end if;
    for it in select * from jsonb_array_elements(p_items) loop exit when array_length(quiz, 1) >= p_n_quiz; quiz := quiz || it; end loop;
  end if;
  for it in select * from jsonb_array_elements(coalesce(p_terms, '[]'::jsonb)) loop trm := trm || it; end loop;
  insert into public.rooms (code, host_id, name, pace, seconds_per_q, n_questions, kind, n_teams, max_players)
    values (c, auth.uid(), trim(p_name), p_pace, p_sec, p_n_quiz + nd, 'team', p_teams, 150) returning id into rid;
  every := case when nd > 0 then greatest(1, p_n_quiz / nd) else p_n_quiz + 1 end;
  while qi < p_n_quiz or di < nd loop
    if qi < p_n_quiz then
      it := quiz[qi + 1];
      select array_agg(x) into opts from jsonb_array_elements_text(it->'options') as x;
      if opts is null or array_length(opts, 1) <> 4 then raise exception 'every question needs exactly 4 options'; end if;
      insert into public.room_questions (room_id, idx, q, options, answer, explain, kind) values (rid, k, it->>'q', opts, (it->>'answer')::int, coalesce(it->>'explain', ''), 'mcq');
      k := k + 1; qi := qi + 1;
    end if;
    if di < nd and ((qi % every = 0) or qi >= p_n_quiz) then
      extra := '[]'::jsonb; label := '';
      for t in 1..p_teams loop
        it := trm[di * p_teams + t];
        extra := extra || jsonb_build_array(jsonb_build_object('term', it->>'term', 'forbidden', coalesce(it->'forbidden', '[]'::jsonb)));
        label := label || case when t > 1 then E'\n' else '' end || public._team_name(t) || ': ' || (it->>'term');
      end loop;
      insert into public.room_questions (room_id, idx, q, options, answer, explain, kind, extra) values (rid, k, label, '{}', 0, '', 'describe', extra);
      k := k + 1; di := di + 1;
    end if;
  end loop;
  return query select rid, c;
end $$;

create or replace function public.room_answer(p_room bigint, p_idx int, p_choice int) returns void
language plpgsql security definer set search_path = public as $$
declare r public.rooms; ans int; spent bigint; ok boolean; pts int;
begin
  if auth.uid() is null then raise exception 'not allowed'; end if;
  perform public._room_tick(p_room);
  select * into r from public.rooms where id = p_room;
  if not found or r.status <> 'question' or r.cur_idx <> p_idx then return; end if;                 -- too late or stale: ignored
  if not exists (select 1 from public.room_players where room_id = p_room and user_id = auth.uid()) then raise exception 'not in room'; end if;
  if now() < r.q_started_at then return; end if;                                                    -- still in the get-ready lead-in
  if now() > r.q_started_at + make_interval(secs => r.seconds_per_q) + interval '1 second' then return; end if;
  select answer into ans from public.room_questions where room_id = p_room and idx = p_idx and kind = 'mcq';
  if not found then return; end if;                                                                 -- describe rounds are answered with room_describe_done
  spent := least(r.seconds_per_q * 1000, greatest(0, (extract(epoch from (now() - r.q_started_at)) * 1000)::bigint));
  ok := p_choice between 0 and 3 and p_choice = ans;
  pts := case when ok then 500 + round(500 * greatest(0, 1 - spent / (r.seconds_per_q * 1000.0)))::int else 0 end;
  insert into public.room_answers (room_id, idx, user_id, choice, correct, points, ms)
    values (p_room, p_idx, auth.uid(), p_choice, ok, pts, spent) on conflict do nothing;       -- the first answer counts
  if found then update public.room_players set score = score + pts where room_id = p_room and user_id = auth.uid(); end if;
end $$;

revoke all on function public._team_name(int), public._describer(bigint, int, int) from public, anon, authenticated;
revoke all on function public.room_set_team(bigint, int), public.room_start(bigint), public.room_state(bigint), public.room_describe_done(bigint, int), public.room_void_team(bigint, int, int),
  public.room_team_board(bigint), public.admin_create_team_room(text, text, int, int, text, text, int, jsonb, jsonb) from public, anon;
grant execute on function public.room_set_team(bigint, int), public.room_start(bigint), public.room_state(bigint), public.room_describe_done(bigint, int), public.room_void_team(bigint, int, int),
  public.room_team_board(bigint), public.admin_create_team_room(text, text, int, int, text, text, int, jsonb, jsonb) to authenticated;

-- ===== update 12: class level editable by admins =====
-- update 12: admins can change a class's level as well as its name.
-- Safe to run again. The existing policy classes_admin already limits updates to admins.
revoke update on public.classes from anon, authenticated;
grant  update (name, level) on public.classes to authenticated;

-- ===== update 13: anonymous visit counter =====
-- DxDrill update 13: anonymous visit counter. One row per device per day, no names, no cookies.
-- Needs updates 1 to 12. Safe to run again.

create table if not exists public.site_visits (
  day    date    not null,
  device text    not null,
  hits   int     not null default 1,
  signed boolean not null default false,
  page   text,
  primary key (day, device)
);
alter table public.site_visits enable row level security;
revoke all on public.site_visits from anon, authenticated;

create or replace function public.visit_ping(p_device text, p_page text, p_signed boolean) returns void
language plpgsql security definer set search_path = public as $$
declare d date := (now() at time zone 'Africa/Lagos')::date;
begin
  if p_device is null or length(p_device) < 8 or length(p_device) > 40 then return; end if;
  -- a daily ceiling so nobody can fill the free database with fake devices
  if (select count(*) from public.site_visits where day = d) >= 5000 then return; end if;
  insert into public.site_visits (day, device, hits, signed, page)
    values (d, p_device, 1, coalesce(p_signed, false), left(coalesce(p_page, ''), 24))
  on conflict (day, device) do update
    set hits = public.site_visits.hits + 1, signed = public.site_visits.signed or excluded.signed;
  if random() < 0.01 then delete from public.site_visits where day < d - 120; end if;
end $$;

create or replace function public.admin_visits(p_days int default 14)
returns table (day date, visitors bigint, signed_in bigint, hits bigint)
language plpgsql security definer stable set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  return query
    select v.day, count(*)::bigint, count(*) filter (where v.signed)::bigint, sum(v.hits)::bigint
    from public.site_visits v
    where v.day >= (now() at time zone 'Africa/Lagos')::date - (greatest(1, least(coalesce(p_days, 14), 90)) - 1)
    group by v.day order by v.day desc;
end $$;

create or replace function public.admin_visit_totals()
returns table (today bigint, week bigint, month bigint, signed_month bigint)
language plpgsql security definer stable set search_path = public as $$
declare d date := (now() at time zone 'Africa/Lagos')::date;
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  return query select
    (select count(distinct device) from public.site_visits where day = d),
    (select count(distinct device) from public.site_visits where day > d - 7),
    (select count(distinct device) from public.site_visits where day > d - 30),
    (select count(distinct device) from public.site_visits where day > d - 30 and signed);
end $$;

revoke all on function public.visit_ping(text, text, boolean), public.admin_visits(int), public.admin_visit_totals() from public, anon, authenticated;
grant execute on function public.visit_ping(text, text, boolean) to anon, authenticated;
grant execute on function public.admin_visits(int), public.admin_visit_totals() to authenticated;

-- ===== update 14: public counts for the home page =====
-- DxDrill update 14: real public counts for the home page (students signed up, questions answered, answered today).
-- The admin's own account and answers are left out. Safe to run again.
create or replace function public.public_stats()
returns table (members bigint, answers bigint, answers_today bigint)
language sql security definer stable set search_path = public as $$
  select
    (select count(*) from public.profiles p where not p.is_admin),
    (select count(*) from public.answers a where a.user_id not in (select id from public.profiles where is_admin)),
    (select count(*) from public.answers a where a.created_at >= (date_trunc('day', now() at time zone 'Africa/Lagos') at time zone 'Africa/Lagos')
        and a.user_id not in (select id from public.profiles where is_admin));
$$;
revoke all on function public.public_stats() from public, anon, authenticated;
grant execute on function public.public_stats() to anon, authenticated;

-- ===== update 15: big screen for live rooms =====
-- DxDrill update 15: big screen for live rooms. A read-only view anyone with the room code can open on a projector.
-- It never shows the answer before the reveal, and never shows describe-it terms while a describe round is running.
-- Needs updates 1 to 11. Safe to run again.

create or replace function public.room_screen(p_code text) returns jsonb
language plpgsql security definer set search_path = public as $$
declare r public.rooms; q public.room_questions; vis boolean; qtext text; qopts text[]; top jsonb; teams jsonb; counts jsonb; tc jsonb;
begin
  select * into r from public.rooms where code = upper(trim(coalesce(p_code, '')));
  if not found then return null; end if;
  perform public._room_tick(r.id);
  select * into r from public.rooms where id = r.id;
  if r.cur_idx >= 0 then select * into q from public.room_questions where room_questions.room_id = r.id and idx = r.cur_idx; end if;
  vis := r.status in ('question', 'reveal') or (r.status = 'finished' and r.cur_idx >= 0);
  if vis then
    if q.kind = 'describe' and r.status = 'question' then
      qtext := 'Describe round. One person on each team describes a term. Guess it out loud!'; qopts := null;
    elsif q.kind = 'describe' then qtext := q.q; qopts := null;
    else qtext := q.q; qopts := q.options; end if;
  end if;
  select coalesce(jsonb_agg(jsonb_build_object('name', s.display_name, 'score', s.score) order by s.score desc, s.display_name), '[]'::jsonb) into top
    from (select p.display_name, rp.score from public.room_players rp join public.profiles p on p.id = rp.user_id where rp.room_id = r.id order by rp.score desc, p.display_name limit 5) s;
  if r.status in ('reveal', 'finished') and q.kind = 'mcq' then
    select to_jsonb(array_agg(c order by g)) into counts from (
      select g, count(a.user_id)::int as c from generate_series(0, 3) g
      left join public.room_answers a on a.room_id = r.id and a.idx = r.cur_idx and a.choice = g group by g) s;
  end if;
  if r.n_teams > 0 then
    select to_jsonb(array_agg(c order by g)) into tc from (
      select g, count(x.user_id)::int as c from generate_series(1, r.n_teams) g left join public.room_players x on x.room_id = r.id and x.team = g group by g) s;
    if r.status in ('reveal', 'finished') then
      select coalesce(jsonb_agg(jsonb_build_object('team', g, 'name', public._team_name(g), 'total',
          round(coalesce((select sum(a.points) from public.room_answers a join public.room_players p on p.room_id = a.room_id and p.user_id = a.user_id where a.room_id = r.id and p.team = g), 0)::numeric / greatest(c.n, 1)
            + coalesce((select sum(tp.points) from public.room_team_points tp where tp.room_id = r.id and tp.team = g), 0)::numeric)) order by g), '[]'::jsonb) into teams
        from generate_series(1, r.n_teams) g cross join lateral (select count(*) as n from public.room_players x where x.room_id = r.id and x.team = g) c;
    end if;
  end if;
  return jsonb_build_object(
    'name', r.name, 'code', r.code, 'status', r.status, 'n', r.n_questions, 'cur_idx', r.cur_idx, 'pace', r.pace, 'sec', r.seconds_per_q,
    'q_kind', case when vis then q.kind end, 'q_text', qtext, 'q_options', to_jsonb(qopts),
    'secs_left', case when r.status = 'question' then greatest(0, extract(epoch from (r.q_started_at + make_interval(secs => r.seconds_per_q) - now()))) else 0 end,
    'lead_left', case when r.status = 'question' then greatest(0, extract(epoch from (r.q_started_at - now()))) else 0 end,
    'reveal_left', case when r.status = 'reveal' and r.pace = 'auto' then greatest(0, 7 - extract(epoch from (now() - r.reveal_at))) else 0 end,
    'players', (select count(*) from public.room_players rp where rp.room_id = r.id),
    'answered', case when not vis then 0 when q.kind = 'describe' then (select count(*) from public.room_team_points tp where tp.room_id = r.id and tp.idx = r.cur_idx and tp.points > 0)
                     else (select count(*) from public.room_answers ra where ra.room_id = r.id and ra.idx = r.cur_idx) end,
    'right_answer', case when r.status in ('reveal', 'finished') and q.kind = 'mcq' then q.answer end,
    'explain', case when r.status in ('reveal', 'finished') then q.explain end,
    'option_counts', counts, 'n_teams', r.n_teams, 'team_counts', tc, 'top', top, 'teams', teams);
end $$;
revoke all on function public.room_screen(text) from public, anon, authenticated;
grant execute on function public.room_screen(text) to anon, authenticated;

-- ===== update 16 =====
-- DxDrill update 16: use a phone as the Hall mode quizmaster (optional).
-- The shared screen publishes a private snapshot (question, answer, buttons) under a short code; the phone reads it and sends button taps back.
-- Anyone who knows the code can open the quizmaster phone view, so the code is the secret. Sessions are deleted after a day.
-- Needs updates 1 to 15. Safe to run again.

create table if not exists public.hall_sessions (
  code       text primary key,
  payload    jsonb,
  cmds       jsonb not null default '[]'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
alter table public.hall_sessions enable row level security;
revoke all on public.hall_sessions from anon, authenticated;

create or replace function public.hall_open() returns text
language plpgsql security definer set search_path = public as $$
declare c text; i int := 0; alpha text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
begin
  delete from public.hall_sessions where updated_at < now() - interval '1 day';
  if (select count(*) from public.hall_sessions where created_at > now() - interval '1 day') >= 400 then raise exception 'busy right now'; end if;
  loop
    c := ''; for k in 1..6 loop c := c || substr(alpha, 1 + floor(random() * length(alpha))::int, 1); end loop;
    begin insert into public.hall_sessions (code) values (c); return c;
    exception when unique_violation then i := i + 1; if i > 8 then raise exception 'busy right now'; end if; end;
  end loop;
end $$;

-- The shared screen: store the latest snapshot and collect any button taps from the phone.
create or replace function public.hall_sync(p_code text, p_payload jsonb) returns jsonb
language plpgsql security definer set search_path = public as $$
declare v jsonb;
begin
  select cmds into v from public.hall_sessions where code = upper(trim(coalesce(p_code, ''))) for update;
  if not found then return null; end if;
  if p_payload is not null and length(p_payload::text) > 20000 then raise exception 'too big'; end if;
  update public.hall_sessions set cmds = '[]'::jsonb, updated_at = now(), payload = coalesce(p_payload, payload) where code = upper(trim(p_code));
  return v;
end $$;

-- The phone: read the latest snapshot.
create or replace function public.hall_pull(p_code text) returns jsonb
language plpgsql security definer stable set search_path = public as $$
declare s public.hall_sessions;
begin
  select * into s from public.hall_sessions where code = upper(trim(coalesce(p_code, '')));
  if not found then return null; end if;
  return jsonb_build_object('payload', s.payload, 'age', extract(epoch from (now() - s.updated_at)));
end $$;

-- The phone: send a button tap.
create or replace function public.hall_cmd(p_code text, p_cmd jsonb) returns void
language plpgsql security definer set search_path = public as $$
declare c text := upper(trim(coalesce(p_code, ''))); clean jsonb;
begin
  if jsonb_typeof(p_cmd) <> 'object' or length(coalesce(p_cmd->>'a', '')) not between 1 and 24 then return; end if;
  clean := jsonb_build_object('a', left(p_cmd->>'a', 24), 'v', left(coalesce(p_cmd->>'v', ''), 24), 'i', left(coalesce(p_cmd->>'i', ''), 4));
  update public.hall_sessions set cmds = case when jsonb_array_length(cmds) >= 20 then cmds else cmds || jsonb_build_array(clean) end where code = c;
end $$;

revoke all on function public.hall_open(), public.hall_sync(text, jsonb), public.hall_pull(text), public.hall_cmd(text, jsonb) from public, anon, authenticated;
grant execute on function public.hall_open(), public.hall_sync(text, jsonb), public.hall_pull(text), public.hall_cmd(text, jsonb) to anon, authenticated;

-- ===== update 17 =====
-- DxDrill update 17: which pages people open (admin only view). One row per device, page and day. No names, no cookies.
-- Needs updates 1 to 13. Safe to run again.

create table if not exists public.page_hits (
  day    date not null,
  device text not null,
  page   text not null,
  hits   int  not null default 1,
  primary key (day, device, page)
);
alter table public.page_hits enable row level security;
revoke all on public.page_hits from anon, authenticated;

create or replace function public.page_ping(p_device text, p_page text) returns void
language plpgsql security definer set search_path = public as $$
declare d date := (now() at time zone 'Africa/Lagos')::date; pg text := lower(coalesce(p_page, ''));
begin
  if p_device is null or length(p_device) < 8 or length(p_device) > 40 then return; end if;
  if pg !~ '^[a-z]{2,14}$' then return; end if;          -- page names only, nothing else gets stored
  -- a daily ceiling so nobody can fill the free database with fake rows
  if (select count(*) from public.page_hits where day = d) >= 20000 then return; end if;
  insert into public.page_hits (day, device, page, hits) values (d, p_device, pg, 1)
  on conflict (day, device, page) do update set hits = public.page_hits.hits + 1;
  if random() < 0.01 then delete from public.page_hits where day < d - 120; end if;
end $$;

create or replace function public.admin_pages(p_days int default 14)
returns table (page text, visitors bigint, loads bigint)
language plpgsql security definer stable set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  return query
    select h.page, count(distinct h.device)::bigint, sum(h.hits)::bigint
    from public.page_hits h
    where h.day >= (now() at time zone 'Africa/Lagos')::date - (greatest(1, least(coalesce(p_days, 14), 90)) - 1)
    group by h.page order by 2 desc, 3 desc;
end $$;

revoke all on function public.page_ping(text, text), public.admin_pages(int) from public, anon, authenticated;
grant execute on function public.page_ping(text, text) to anon, authenticated;
grant execute on function public.admin_pages(int) to authenticated;

-- ===== update 18 =====
-- DxDrill update 18: admin activity views. Who answers a lot, and which topics are running dry. Admin only.
-- Needs updates 1 to 14. Safe to run again.

-- Answers today, this week, and how many people (admin accounts are left out).
create or replace function public.admin_activity_summary()
returns table (answers_today bigint, answers_7d bigint, people_today bigint, people_7d bigint)
language plpgsql security definer stable set search_path = public as $$
declare d date := (now() at time zone 'Africa/Lagos')::date;
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  return query
  select count(*) filter (where (a.created_at at time zone 'Africa/Lagos')::date = d),
         count(*) filter (where (a.created_at at time zone 'Africa/Lagos')::date > d - 7),
         count(distinct a.user_id) filter (where (a.created_at at time zone 'Africa/Lagos')::date = d),
         count(distinct a.user_id) filter (where (a.created_at at time zone 'Africa/Lagos')::date > d - 7)
  from public.answers a join public.profiles p on p.id = a.user_id
  where not p.is_admin and a.created_at > now() - interval '8 days';
end $$;

-- The most active people. A repeat is an answer to a question the same person had already answered in this period.
create or replace function public.admin_active_people(p_days int default 7, p_limit int default 30)
returns table (display_name text, class_id text, answers bigint, distinct_questions bigint, repeat_pct int)
language plpgsql security definer stable set search_path = public as $$
declare since timestamptz := now() - make_interval(days => greatest(1, least(coalesce(p_days, 7), 60)));
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  return query
  select p.display_name, p.class_id, count(*)::bigint, count(distinct a.question_id)::bigint,
         round(100.0 * (count(*) - count(distinct a.question_id)) / count(*))::int
  from public.answers a join public.profiles p on p.id = a.user_id
  where a.created_at >= since and not p.is_admin
  group by p.id, p.display_name, p.class_id
  order by 3 desc
  limit least(greatest(coalesce(p_limit, 30), 1), 100);
end $$;

-- Per topic: how many questions, how many people have tried it, how many have answered at least 80% of its questions.
-- The page sends {"topic-id": ["question-id", ...], ...} because the database does not know which topic a question is in.
create or replace function public.admin_topic_coverage(p_map jsonb)
returns table (topic text, questions int, people bigint, finished bigint, answers bigint, accuracy int)
language plpgsql security definer stable set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  if p_map is null or jsonb_typeof(p_map) <> 'object' or length(p_map::text) > 400000 then raise exception 'bad input'; end if;
  return query
  with m as (select t.key as tp, e.qid from jsonb_each(p_map) t, jsonb_array_elements_text(t.value) e(qid)),
  tot as (select m.tp, count(distinct m.qid)::int n from m group by m.tp),
  ans as (
    select m.tp, a.user_id, a.question_id, a.correct
    from m join public.answers a on a.question_id = m.qid
    join public.profiles p on p.id = a.user_id and not p.is_admin),
  per as (select s.tp, s.user_id, count(distinct s.question_id) seen from ans s group by s.tp, s.user_id),
  agg as (select s.tp, count(*) n, count(*) filter (where s.correct) ok from ans s group by s.tp)
  select tot.tp, tot.n,
         coalesce((select count(*) from per where per.tp = tot.tp), 0)::bigint,
         coalesce((select count(*) from per where per.tp = tot.tp and per.seen >= ceil(tot.n * 0.8)), 0)::bigint,
         coalesce(agg.n, 0)::bigint,
         case when coalesce(agg.n, 0) = 0 then null else round(100.0 * agg.ok / agg.n)::int end
  from tot left join agg on agg.tp = tot.tp
  order by 4 desc, 3 desc, 2;
end $$;

revoke all on function public.admin_activity_summary(), public.admin_active_people(int, int), public.admin_topic_coverage(jsonb) from public, anon, authenticated;
grant execute on function public.admin_activity_summary(), public.admin_active_people(int, int), public.admin_topic_coverage(jsonb) to authenticated;

-- ===== update 19 =====
-- DxDrill update 19: the questions students miss most (admin only).
-- Needs update 18 (or at least the answers table). Safe to run again.

create or replace function public.admin_missed_questions(p_days int default 30, p_min int default 5, p_limit int default 20)
returns table (question_id text, people bigint, answers bigint, right_pct int)
language plpgsql security definer stable set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  return query
  select a.question_id, count(distinct a.user_id)::bigint, count(*)::bigint,
         round(100.0 * count(*) filter (where a.correct) / count(*))::int
  from public.answers a join public.profiles p on p.id = a.user_id
  where not p.is_admin and a.created_at >= now() - make_interval(days => greatest(1, least(coalesce(p_days, 30), 365)))
  group by a.question_id
  having count(*) >= greatest(coalesce(p_min, 5), 3)
  order by 4 asc, 3 desc
  limit least(greatest(coalesce(p_limit, 20), 1), 100);
end $$;

revoke all on function public.admin_missed_questions(int, int, int) from public, anon, authenticated;
grant execute on function public.admin_missed_questions(int, int, int) to authenticated;


-- ===== Update 20: True/False activity, admin analytics and fair leaderboard points =====
-- Run this once in Supabase SQL Editor after updates 1-19. Safe to run again.

create table if not exists public.tf_attempts (
  user_id        uuid not null default auth.uid() references auth.users(id) on delete cascade,
  attempt_id     text not null check (char_length(attempt_id) between 8 and 80),
  stem_id        text not null check (char_length(stem_id) between 1 and 80),
  topic_id       text not null check (char_length(topic_id) between 1 and 80),
  answered_count smallint not null check (answered_count between 1 and 5),
  correct_count  smallint not null check (correct_count between 0 and answered_count),
  total_count    smallint not null check (total_count between 4 and 5 and answered_count <= total_count),
  created_at     timestamptz not null default now(),
  primary key (user_id, attempt_id, stem_id)
);
create index if not exists tf_attempts_created on public.tf_attempts (created_at);
create index if not exists tf_attempts_user_created on public.tf_attempts (user_id, created_at);
create index if not exists tf_attempts_topic_created on public.tf_attempts (topic_id, created_at);
alter table public.tf_attempts enable row level security;
drop policy if exists tf_attempts_insert_self on public.tf_attempts;
create policy tf_attempts_insert_self on public.tf_attempts for insert to authenticated
  with check (user_id = auth.uid());
revoke all on public.tf_attempts from anon, authenticated;
grant insert on public.tf_attempts to authenticated;
drop trigger if exists tf_attempts_daily_limit on public.tf_attempts;
create trigger tf_attempts_daily_limit before insert on public.tf_attempts
  for each row execute function public.limit_daily_inserts(500);

-- A True/False stem earns at most one leaderboard point, and only when every statement
-- was answered and at least 60% were correct. Repeat attempts never multiply the point.
create or replace function public.student_leaderboard(p_days int default 7, p_class text default null)
returns table (display_name text, class_id text, points bigint)
language sql security definer stable set search_path = public as $$
  with scored as (
    select a.user_id, 'mcq:' || a.question_id as item_key
    from public.answers a
    join public.valid_questions v on v.id = a.question_id
    where a.correct and (
      p_days = 0
      or (p_days = -1 and (a.created_at at time zone 'Africa/Lagos')::date = (now() at time zone 'Africa/Lagos')::date)
      or (p_days > 0 and a.created_at > now() - make_interval(days => p_days))
    )
    union
    select t.user_id, 'tf:' || t.stem_id as item_key
    from public.tf_attempts t
    where t.answered_count = t.total_count
      and t.correct_count >= ceil(t.total_count * 0.6)::int
      and (
        p_days = 0
        or (p_days = -1 and (t.created_at at time zone 'Africa/Lagos')::date = (now() at time zone 'Africa/Lagos')::date)
        or (p_days > 0 and t.created_at > now() - make_interval(days => p_days))
      )
  )
  select p.display_name, p.class_id, count(distinct s.item_key)::bigint
  from scored s join public.profiles p on p.id = s.user_id
  where p_class is null or p.class_id = p_class
  group by p.id, p.display_name, p.class_id
  order by 3 desc, p.display_name
  limit 50
$$;

create or replace function public.class_leaderboard(p_days int default 7)
returns table (class_id text, players bigint, points bigint, per_player numeric)
language sql security definer stable set search_path = public as $$
  with scored as (
    select a.user_id, 'mcq:' || a.question_id as item_key
    from public.answers a
    join public.valid_questions v on v.id = a.question_id
    where a.correct and (
      p_days = 0
      or (p_days = -1 and (a.created_at at time zone 'Africa/Lagos')::date = (now() at time zone 'Africa/Lagos')::date)
      or (p_days > 0 and a.created_at > now() - make_interval(days => p_days))
    )
    union
    select t.user_id, 'tf:' || t.stem_id as item_key
    from public.tf_attempts t
    where t.answered_count = t.total_count
      and t.correct_count >= ceil(t.total_count * 0.6)::int
      and (
        p_days = 0
        or (p_days = -1 and (t.created_at at time zone 'Africa/Lagos')::date = (now() at time zone 'Africa/Lagos')::date)
        or (p_days > 0 and t.created_at > now() - make_interval(days => p_days))
      )
  ), u as (
    select p.class_id, p.id, count(distinct s.item_key)::bigint as pts
    from scored s join public.profiles p on p.id = s.user_id
    where p.class_id is not null
    group by p.class_id, p.id
  )
  select u.class_id, count(*)::bigint, sum(u.pts)::bigint,
         round(sum(u.pts)::numeric / count(*), 1)
  from u group by u.class_id order by 4 desc
$$;
revoke all on function public.student_leaderboard(int, text) from public, anon;
revoke all on function public.class_leaderboard(int) from public, anon;
grant execute on function public.student_leaderboard(int, text) to authenticated;
grant execute on function public.class_leaderboard(int) to authenticated;

-- Public totals combine MCQ answer rows and individual True/False statements answered.
create or replace function public.public_stats()
returns table (members bigint, answers bigint, answers_today bigint)
language sql security definer stable set search_path = public as $$
  select
    (select count(*) from public.profiles p where not p.is_admin),
    (select count(*) from public.answers a where a.user_id not in (select id from public.profiles where is_admin))
      + (select coalesce(sum(t.answered_count), 0) from public.tf_attempts t where t.user_id not in (select id from public.profiles where is_admin)),
    (select count(*) from public.answers a where a.created_at >= (date_trunc('day', now() at time zone 'Africa/Lagos') at time zone 'Africa/Lagos')
        and a.user_id not in (select id from public.profiles where is_admin))
      + (select coalesce(sum(t.answered_count), 0) from public.tf_attempts t
        where t.created_at >= (date_trunc('day', now() at time zone 'Africa/Lagos') at time zone 'Africa/Lagos')
          and t.user_id not in (select id from public.profiles where is_admin));
$$;
revoke all on function public.public_stats() from public, anon, authenticated;
grant execute on function public.public_stats() to anon, authenticated;

drop function if exists public.admin_activity_summary();
create function public.admin_activity_summary()
returns table (
  answers_today bigint, answers_7d bigint, people_today bigint, people_7d bigint,
  mcq_answers_today bigint, tf_statements_today bigint, tf_stems_today bigint,
  tf_statements_7d bigint, tf_stems_7d bigint, tf_accuracy_7d int
)
language plpgsql security definer stable set search_path = public as $$
declare d date := (now() at time zone 'Africa/Lagos')::date;
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  return query
  with mcq as (
    select a.user_id, a.created_at
    from public.answers a join public.profiles p on p.id = a.user_id
    where not p.is_admin and a.created_at >= now() - interval '7 days'
  ), tf as (
    select t.user_id, t.created_at, t.answered_count, t.correct_count, t.total_count
    from public.tf_attempts t join public.profiles p on p.id = t.user_id
    where not p.is_admin and t.created_at >= now() - interval '7 days'
  ), people as (
    select user_id, created_at from mcq
    union all
    select user_id, created_at from tf
  )
  select
    (select count(*) from mcq where (created_at at time zone 'Africa/Lagos')::date = d)
      + (select coalesce(sum(answered_count), 0) from tf where (created_at at time zone 'Africa/Lagos')::date = d),
    (select count(*) from mcq) + (select coalesce(sum(answered_count), 0) from tf),
    (select count(distinct user_id) from people where (created_at at time zone 'Africa/Lagos')::date = d),
    (select count(distinct user_id) from people),
    (select count(*) from mcq where (created_at at time zone 'Africa/Lagos')::date = d),
    (select coalesce(sum(answered_count), 0) from tf where (created_at at time zone 'Africa/Lagos')::date = d),
    (select count(*) from tf where (created_at at time zone 'Africa/Lagos')::date = d),
    (select coalesce(sum(answered_count), 0) from tf),
    (select count(*) from tf),
    (select case when coalesce(sum(answered_count), 0) = 0 then null
      else round(100.0 * sum(correct_count) / sum(answered_count))::int end from tf);
end $$;

create or replace function public.admin_tf_active_people(p_days int default 7, p_limit int default 20)
returns table (
  display_name text, class_id text, stems_attempted bigint, stems_completed bigint,
  statements bigint, correct bigint, accuracy int
)
language plpgsql security definer stable set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  return query
  select p.display_name, p.class_id, count(*)::bigint,
    count(*) filter (where t.answered_count = t.total_count)::bigint,
    sum(t.answered_count)::bigint, sum(t.correct_count)::bigint,
    round(100.0 * sum(t.correct_count) / nullif(sum(t.answered_count), 0))::int
  from public.tf_attempts t join public.profiles p on p.id = t.user_id
  where not p.is_admin and t.created_at >= now() - make_interval(days => greatest(1, least(coalesce(p_days, 7), 60)))
  group by p.id, p.display_name, p.class_id
  order by sum(t.answered_count) desc
  limit least(greatest(coalesce(p_limit, 20), 1), 100);
end $$;

create or replace function public.admin_tf_topic_activity(p_days int default 30)
returns table (topic text, people bigint, stems_attempted bigint, statements bigint, accuracy int)
language plpgsql security definer stable set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  return query
  select t.topic_id, count(distinct t.user_id)::bigint, count(*)::bigint,
    sum(t.answered_count)::bigint,
    round(100.0 * sum(t.correct_count) / nullif(sum(t.answered_count), 0))::int
  from public.tf_attempts t join public.profiles p on p.id = t.user_id
  where not p.is_admin and t.created_at >= now() - make_interval(days => greatest(1, least(coalesce(p_days, 30), 365)))
  group by t.topic_id
  order by sum(t.answered_count) desc;
end $$;

create or replace function public.admin_members(p_search text default '', p_class text default null, p_limit int default 50)
returns table (user_id uuid, display_name text, class_id text, email text, points bigint, answers_total bigint, joined timestamptz, is_admin boolean)
language plpgsql security definer stable set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  return query
  select p.id, p.display_name, p.class_id, u.email::text,
    (select count(distinct a.question_id) from public.answers a join public.valid_questions v on v.id = a.question_id where a.user_id = p.id and a.correct)
      + (select count(distinct t.stem_id) from public.tf_attempts t where t.user_id = p.id and t.answered_count = t.total_count and t.correct_count >= ceil(t.total_count * 0.6)::int),
    (select count(*) from public.answers a where a.user_id = p.id)
      + (select coalesce(sum(t.answered_count), 0) from public.tf_attempts t where t.user_id = p.id),
    p.created_at, p.is_admin
  from public.profiles p join auth.users u on u.id = p.id
  where (coalesce(p_class, '') = '' or p.class_id = p_class)
    and (coalesce(p_search, '') = '' or p.display_name ilike '%' || p_search || '%' or u.email ilike '%' || p_search || '%')
  order by p.created_at desc
  limit least(greatest(p_limit, 1), 200);
end $$;

create or replace function public.admin_clear_points(p_id uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  delete from public.answers where user_id = p_id;
  delete from public.tf_attempts where user_id = p_id;
end $$;

revoke all on function public.admin_activity_summary(), public.admin_tf_active_people(int, int), public.admin_tf_topic_activity(int) from public, anon;
grant execute on function public.admin_activity_summary(), public.admin_tf_active_people(int, int), public.admin_tf_topic_activity(int) to authenticated;

create or replace function public.my_tf_activity()
returns table (
  stems_attempted bigint, stems_completed bigint, statements bigint,
  correct bigint, accuracy int, last_activity timestamptz
)
language sql security definer stable set search_path = public as $$
  select count(*)::bigint,
    count(*) filter (where t.answered_count = t.total_count)::bigint,
    coalesce(sum(t.answered_count), 0)::bigint,
    coalesce(sum(t.correct_count), 0)::bigint,
    case when coalesce(sum(t.answered_count), 0) = 0 then null
      else round(100.0 * sum(t.correct_count) / sum(t.answered_count))::int end,
    max(t.created_at)
  from public.tf_attempts t
  where t.user_id = auth.uid()
$$;
revoke all on function public.my_tf_activity() from public, anon;
grant execute on function public.my_tf_activity() to authenticated;


-- ===== Update 21: combined personal learning progress =====
-- Run once after update-20.sql. Safe to run again.
-- The browser supplies the current topic -> question ID map because topic membership
-- lives in the question bank, not in the historical answers table.

create or replace function public.my_learning_progress(p_map jsonb)
returns jsonb
language plpgsql security definer stable set search_path = public as $$
declare result jsonb;
begin
  if auth.uid() is null then raise exception 'not signed in'; end if;
  if p_map is null or jsonb_typeof(p_map) <> 'object' or length(p_map::text) > 400000 then
    raise exception 'bad topic map';
  end if;
  with topic_questions as (
    select t.key as topic, q.question_id
    from jsonb_each(p_map) t
    cross join lateral jsonb_array_elements_text(t.value) q(question_id)
  ), mcq as (
    select tq.topic, a.question_id, a.correct, a.created_at
    from topic_questions tq
    join public.answers a on a.question_id = tq.question_id
    where a.user_id = auth.uid()
  ), tf as (
    select t.topic_id as topic, t.stem_id, t.answered_count, t.correct_count,
      t.total_count, t.created_at
    from public.tf_attempts t where t.user_id = auth.uid()
  ), mcq_topic as (
    select topic, count(*)::bigint as attempts,
      count(*) filter (where correct)::bigint as correct,
      round(100.0 * count(*) filter (where correct) / nullif(count(*), 0))::int as accuracy
    from mcq group by topic
  ), tf_topic as (
    select topic, count(*)::bigint as stems,
      coalesce(sum(answered_count), 0)::bigint as statements,
      coalesce(sum(correct_count), 0)::bigint as correct,
      case when coalesce(sum(answered_count), 0) = 0 then null
        else round(100.0 * sum(correct_count) / sum(answered_count))::int end as accuracy
    from tf group by topic
  ), topic_rows as (
    select coalesce(m.topic, t.topic) as topic,
      coalesce(m.attempts, 0)::bigint as mcq_attempts,
      coalesce(m.correct, 0)::bigint as mcq_correct,
      m.accuracy as mcq_accuracy,
      coalesce(t.stems, 0)::bigint as tf_stems,
      coalesce(t.statements, 0)::bigint as tf_statements,
      coalesce(t.correct, 0)::bigint as tf_correct,
      t.accuracy as tf_accuracy
    from mcq_topic m full join tf_topic t on t.topic = m.topic
  ), recent as (
    select 'mcq'::text as kind, question_id as item_id, topic,
      1::bigint as answered, (case when correct then 1 else 0 end)::bigint as correct,
      created_at
    from mcq
    union all
    select 'tf', stem_id, topic, answered_count::bigint, correct_count::bigint, created_at
    from tf
  )
  select jsonb_build_object(
    'mcq_attempts', (select count(*) from mcq),
    'mcq_correct', (select count(*) from mcq where correct),
    'mcq_questions', (select count(distinct question_id) from mcq),
    'mcq_accuracy', (select case when count(*) = 0 then null else round(100.0 * count(*) filter (where correct) / count(*))::int end from mcq),
    'tf_stems_attempted', (select count(*) from tf),
    'tf_stems_completed', (select count(*) from tf where answered_count = total_count),
    'tf_statements', (select coalesce(sum(answered_count), 0) from tf),
    'tf_correct', (select coalesce(sum(correct_count), 0) from tf),
    'tf_accuracy', (select case when coalesce(sum(answered_count), 0) = 0 then null else round(100.0 * sum(correct_count) / sum(answered_count))::int end from tf),
    'overall_attempts', (select count(*) from mcq) + (select coalesce(sum(answered_count), 0) from tf),
    'overall_correct', (select count(*) from mcq where correct) + (select coalesce(sum(correct_count), 0) from tf),
    'overall_accuracy', (select case when (select count(*) from mcq) + (select coalesce(sum(answered_count), 0) from tf) = 0 then null
      else round(100.0 * ((select count(*) from mcq where correct) + (select coalesce(sum(correct_count), 0) from tf)) /
        ((select count(*) from mcq) + (select coalesce(sum(answered_count), 0) from tf)))::int end),
    'last_activity', greatest((select max(created_at) from mcq), (select max(created_at) from tf)),
    'topics', coalesce((select jsonb_agg(to_jsonb(topic_rows) order by (mcq_attempts + tf_statements) desc, topic) from topic_rows), '[]'::jsonb),
    'recent', coalesce((select jsonb_agg(to_jsonb(r) order by created_at desc) from (select * from recent order by created_at desc limit 12) r), '[]'::jsonb)
  ) into result;
  return result;
end $$;
revoke all on function public.my_learning_progress(jsonb) from public, anon;
grant execute on function public.my_learning_progress(jsonb) to authenticated;


-- ===== Update 22: signed-in review of previously missed MCQs =====
-- Run once after update-21.sql. Safe to run again.
-- Returns question IDs and aggregate history only; question text and explanations
-- remain in the current question bank. Only the authenticated learner's rows are read.

create or replace function public.my_review_mistakes()
returns table (
  question_id text,
  attempts bigint,
  wrong_attempts bigint,
  last_attempt_correct boolean,
  last_attempt_at timestamptz
)
language plpgsql security definer stable set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'not signed in'; end if;
  return query
    select a.question_id,
      count(*)::bigint as attempts,
      count(*) filter (where not a.correct)::bigint as wrong_attempts,
      (array_agg(a.correct order by a.created_at desc, a.id desc))[1] as last_attempt_correct,
      max(a.created_at) as last_attempt_at
    from public.answers a
    where a.user_id = auth.uid()
    group by a.question_id
    having bool_or(not a.correct)
    order by max(a.created_at) desc
    limit 500;
end $$;

revoke all on function public.my_review_mistakes() from public, anon;
grant execute on function public.my_review_mistakes() to authenticated;


-- ===== Update 23: personal learning analytics =====
-- Run after update-22.sql. Safe to run again; reads existing answer history only.
create or replace function public.my_learning_analytics(p_map jsonb)
returns jsonb language plpgsql security definer stable set search_path = public as $$
declare result jsonb; today_local date := (now() at time zone 'Africa/Lagos')::date;
begin
  if auth.uid() is null then raise exception 'not signed in'; end if;
  if p_map is null or jsonb_typeof(p_map) <> 'object' or length(p_map::text) > 400000 then raise exception 'bad topic map'; end if;
  with topic_questions as (
    select t.key as topic, q.question_id from jsonb_each(p_map) t cross join lateral jsonb_array_elements_text(t.value) q(question_id)
  ), activity as (
    select a.created_at, (a.created_at at time zone 'Africa/Lagos')::date as day, tq.topic, 'mcq'::text as kind, 1::bigint as answered, (case when a.correct then 1 else 0 end)::bigint as correct
    from public.answers a join topic_questions tq on tq.question_id = a.question_id where a.user_id = auth.uid() and a.created_at >= now() - interval '28 days'
    union all
    select t.created_at, (t.created_at at time zone 'Africa/Lagos')::date, t.topic_id, 'tf', t.answered_count::bigint, t.correct_count::bigint
    from public.tf_attempts t where t.user_id = auth.uid() and t.created_at >= now() - interval '28 days'
  ), days as (
    select generate_series(today_local - 13, today_local, interval '1 day')::date as day
  ), daily as (
    select d.day, coalesce(sum(a.answered),0)::bigint as responses, coalesce(sum(a.correct),0)::bigint as correct,
      coalesce(sum(a.answered) filter (where a.kind='mcq'),0)::bigint as mcq_responses,
      coalesce(sum(a.answered) filter (where a.kind='tf'),0)::bigint as tf_statements
    from days d left join activity a on a.day=d.day group by d.day
  ), topic_periods as (
    select topic, sum(answered) filter (where day >= today_local - 13)::bigint as current_responses,
      sum(correct) filter (where day >= today_local - 13)::bigint as current_correct,
      sum(answered) filter (where day < today_local - 13)::bigint as previous_responses,
      sum(correct) filter (where day < today_local - 13)::bigint as previous_correct
    from activity group by topic
  ), topic_rows as (
    select topic, coalesce(current_responses,0)::bigint as current_responses, coalesce(previous_responses,0)::bigint as previous_responses,
      case when coalesce(current_responses,0)=0 then null else round(100.0*current_correct/current_responses)::int end as current_accuracy,
      case when coalesce(previous_responses,0)=0 then null else round(100.0*previous_correct/previous_responses)::int end as previous_accuracy
    from topic_periods
  )
  select jsonb_build_object(
    'daily', coalesce((select jsonb_agg(to_jsonb(daily) order by day) from daily),'[]'::jsonb),
    'topics', coalesce((select jsonb_agg(to_jsonb(topic_rows) order by current_responses desc, topic) from topic_rows),'[]'::jsonb),
    'responses_7d', coalesce((select sum(responses) from daily where day >= today_local - 6),0),
    'active_days_14d', (select count(*) from daily where responses > 0),
    'responses_14d', coalesce((select sum(responses) from daily),0)
  ) into result;
  return result;
end $$;
revoke all on function public.my_learning_analytics(jsonb) from public, anon;
grant execute on function public.my_learning_analytics(jsonb) to authenticated;


-- Phase 6: account-synchronised spaced-repetition card schedules.
create table if not exists public.card_reviews (
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  card_id text not null check (char_length(card_id) between 1 and 300),
  card_kind text not null check (card_kind in ('term','question')),
  topic_id text not null check (char_length(topic_id) between 1 and 160),
  box_no smallint not null default 0 check (box_no between 0 and 6),
  due_date date not null,
  updated_at timestamptz not null default now(),
  primary key (user_id, card_id)
);
alter table public.card_reviews enable row level security;
drop policy if exists card_reviews_read_own on public.card_reviews;
create policy card_reviews_read_own on public.card_reviews for select to authenticated using (auth.uid() = user_id);
drop policy if exists card_reviews_insert_own on public.card_reviews;
create policy card_reviews_insert_own on public.card_reviews for insert to authenticated with check (auth.uid() = user_id);
drop policy if exists card_reviews_update_own on public.card_reviews;
create policy card_reviews_update_own on public.card_reviews for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);
grant select, insert, update on public.card_reviews to authenticated;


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


-- ===== Consolidated fresh-install migrations (updates 24, 26-27, 30-38, 40-41) =====
-- These additive schema migrations are included here so a fresh installation
-- receives the same database features as an installation upgraded in stages.
-- Update 25 (scheduled push delivery) remains a separate opt-in operational step:
-- it requires the Edge Function, Vault secret and pg_cron/pg_net configuration.
-- Update 39 is a one-off correction for a specific legacy content collection and
-- is intentionally not part of a clean fresh installation.


-- ===== Begin update 24 =====
-- DxDrill study reminders: account-linked preferences, device subscriptions and delivery deduplication.
-- Run once in Supabase SQL Editor after the existing setup.sql / update migrations.
-- No private VAPID keys or service-role credentials belong in this file.

create table if not exists public.study_reminder_preferences (
  user_id uuid primary key references auth.users(id) on delete cascade,
  enabled boolean not null default false,
  local_time time not null default '19:00',
  timezone text not null default 'Africa/Lagos',
  days_of_week smallint[] not null default array[1,2,3,4,5,6,7]::smallint[],
  quiet_start time,
  quiet_end time,
  reminder_type text not null default 'daily_practice'
    check (reminder_type in ('daily_practice')),
  updated_at timestamptz not null default now(),
  constraint reminder_timezone_not_blank check (length(trim(timezone)) between 1 and 80),
  constraint reminder_days_valid check (
    cardinality(days_of_week) between 1 and 7
    and days_of_week <@ array[1,2,3,4,5,6,7]::smallint[]
  ),
  constraint reminder_quiet_hours_pair check (
    (quiet_start is null and quiet_end is null)
    or (quiet_start is not null and quiet_end is not null)
  )
);

create table if not exists public.study_push_subscriptions (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  endpoint text not null unique check (length(endpoint) between 1 and 2048),
  p256dh text not null check (length(p256dh) between 1 and 256),
  auth text not null check (length(auth) between 1 and 256),
  user_agent text not null default '' check (length(user_agent) <= 500),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  last_success_at timestamptz
);
create index if not exists study_push_subscriptions_user on public.study_push_subscriptions(user_id);

-- One reminder category per account and local calendar day, preventing duplicate sends
-- when the scheduler retries or the user has several subscribed devices.
create table if not exists public.study_reminder_deliveries (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  reminder_type text not null default 'daily_practice'
    check (reminder_type in ('daily_practice')),
  local_date date not null,
  status text not null default 'queued'
    check (status in ('queued','sent','failed','skipped')),
  created_at timestamptz not null default now(),
  sent_at timestamptz,
  error_code text,
  unique (user_id, reminder_type, local_date)
);
create index if not exists study_reminder_deliveries_pending
  on public.study_reminder_deliveries(status, created_at);

alter table public.study_reminder_preferences enable row level security;
alter table public.study_push_subscriptions enable row level security;
alter table public.study_reminder_deliveries enable row level security;

drop policy if exists study_reminder_preferences_read_own on public.study_reminder_preferences;
create policy study_reminder_preferences_read_own on public.study_reminder_preferences
  for select to authenticated using (user_id = auth.uid());
drop policy if exists study_reminder_preferences_insert_own on public.study_reminder_preferences;
create policy study_reminder_preferences_insert_own on public.study_reminder_preferences
  for insert to authenticated with check (user_id = auth.uid());
drop policy if exists study_reminder_preferences_update_own on public.study_reminder_preferences;
create policy study_reminder_preferences_update_own on public.study_reminder_preferences
  for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
drop policy if exists study_reminder_preferences_delete_own on public.study_reminder_preferences;
create policy study_reminder_preferences_delete_own on public.study_reminder_preferences
  for delete to authenticated using (user_id = auth.uid());

drop policy if exists study_push_subscriptions_read_own on public.study_push_subscriptions;
create policy study_push_subscriptions_read_own on public.study_push_subscriptions
  for select to authenticated using (user_id = auth.uid());
drop policy if exists study_push_subscriptions_insert_own on public.study_push_subscriptions;
create policy study_push_subscriptions_insert_own on public.study_push_subscriptions
  for insert to authenticated with check (user_id = auth.uid());
drop policy if exists study_push_subscriptions_delete_own on public.study_push_subscriptions;
create policy study_push_subscriptions_delete_own on public.study_push_subscriptions
  for delete to authenticated using (user_id = auth.uid());

-- Students may see their own delivery history, but only the server-side scheduler
-- (service role) can create, update or mark deliveries.
drop policy if exists study_reminder_deliveries_read_own on public.study_reminder_deliveries;
create policy study_reminder_deliveries_read_own on public.study_reminder_deliveries
  for select to authenticated using (user_id = auth.uid());

revoke all on public.study_reminder_preferences from anon, authenticated;
revoke all on public.study_push_subscriptions from anon, authenticated;
revoke all on public.study_reminder_deliveries from anon, authenticated;
grant select, insert, update, delete on public.study_reminder_preferences to authenticated;
grant select, insert, delete on public.study_push_subscriptions to authenticated;
grant select on public.study_reminder_deliveries to authenticated;
grant all on public.study_reminder_preferences, public.study_push_subscriptions,
  public.study_reminder_deliveries to service_role;
grant usage, select on sequence public.study_reminder_deliveries_id_seq to service_role;

comment on table public.study_reminder_preferences is
  'Per-account opt-in study reminder schedule. Times are interpreted in the saved IANA timezone.';
comment on table public.study_push_subscriptions is
  'Per-device Web Push subscriptions. Endpoint keys are private user data and are never exposed to other accounts.';
comment on table public.study_reminder_deliveries is
  'Server-managed idempotency log; unique per account, reminder type and local calendar date.';

-- ===== End update 24 =====


-- ===== Begin update 26 =====
-- DxDrill study reminder retry support.
-- Run once in Supabase SQL Editor after the original reminder migrations.
-- New deliveries are inserted normally. Existing failed/skipped deliveries may be
-- reclaimed for retry; queued/sent deliveries remain deduplicated.

create or replace function public.claim_study_reminder_delivery(
  p_user_id uuid,
  p_reminder_type text,
  p_local_date date
)
returns bigint
language plpgsql
security definer
set search_path = ''
as $$
declare
  claimed_id bigint;
begin
  if p_reminder_type <> 'daily_practice' then
    raise exception 'Unsupported reminder type';
  end if;

  insert into public.study_reminder_deliveries as existing (
    user_id, reminder_type, local_date, status, created_at, sent_at, error_code
  )
  values (
    p_user_id, p_reminder_type, p_local_date, 'queued', now(), null, null
  )
  on conflict (user_id, reminder_type, local_date)
  do update set
    status = 'queued',
    created_at = now(),
    sent_at = null,
    error_code = null
  where existing.status in ('failed', 'skipped')
  returning id into claimed_id;

  return claimed_id;
end;
$$;

revoke all on function public.claim_study_reminder_delivery(uuid, text, date) from public, anon, authenticated;
grant execute on function public.claim_study_reminder_delivery(uuid, text, date) to service_role;

comment on function public.claim_study_reminder_delivery(uuid, text, date) is
  'Atomically creates a daily reminder delivery or reclaims failed/skipped delivery rows for retry without duplicating queued/sent reminders.';

-- ===== End update 26 =====


-- ===== Begin update 27 =====
-- DxDrill account-synchronised study streaks.
-- Run once in Supabase SQL Editor. Existing device streak history is merged on first sign-in.

create table if not exists public.study_streak_days (
  user_id uuid not null references auth.users(id) on delete cascade,
  local_date date not null,
  created_at timestamptz not null default now(),
  primary key (user_id, local_date)
);
alter table public.study_streak_days enable row level security;

create table if not exists public.study_streak_summaries (
  user_id uuid primary key references auth.users(id) on delete cascade,
  best_streak integer not null default 0 check (best_streak >= 0),
  updated_at timestamptz not null default now()
);
alter table public.study_streak_summaries enable row level security;

drop policy if exists "Users read own streak days" on public.study_streak_days;
create policy "Users read own streak days" on public.study_streak_days
  for select to authenticated using (auth.uid() = user_id);
drop policy if exists "Users read own streak summary" on public.study_streak_summaries;
create policy "Users read own streak summary" on public.study_streak_summaries
  for select to authenticated using (auth.uid() = user_id);

create or replace function public.sync_my_streak(p_days date[], p_best integer default 0)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := auth.uid();
  all_days jsonb;
  computed_best integer := 0;
  current_run integer := 0;
  latest_day date;
begin
  if uid is null then raise exception 'not signed in'; end if;
  if coalesce(array_length(p_days, 1), 0) > 10000 then raise exception 'too many streak dates'; end if;
  if coalesce(p_best, 0) < 0 or coalesce(p_best, 0) > 100000 then raise exception 'invalid best streak'; end if;

  insert into public.study_streak_days(user_id, local_date)
  select uid, d from unnest(coalesce(p_days, array[]::date[])) d
  where d <= (now() at time zone 'Africa/Lagos')::date
  on conflict (user_id, local_date) do nothing;

  with ordered as (
    select local_date,
      local_date - (row_number() over (order by local_date))::integer as grp
    from public.study_streak_days where user_id = uid
  ), runs as (
    select count(*)::integer as n from ordered group by grp
  )
  select coalesce(max(n), 0) into computed_best from runs;

  insert into public.study_streak_summaries(user_id, best_streak, updated_at)
  values (uid, greatest(computed_best, coalesce(p_best,0)), now())
  on conflict (user_id) do update
    set best_streak = greatest(public.study_streak_summaries.best_streak, excluded.best_streak),
        updated_at = now();

  select max(local_date) into latest_day from public.study_streak_days where user_id = uid;
  if latest_day is not null then
    with recursive back as (
      select latest_day as d
      union all
      select b.d - 1 from back b
      where exists (select 1 from public.study_streak_days x where x.user_id = uid and x.local_date = b.d - 1)
    )
    select count(*)::integer into current_run from back;
  end if;

  select coalesce(jsonb_agg(to_char(local_date, 'YYYY-MM-DD') order by local_date), '[]'::jsonb)
    into all_days from public.study_streak_days where user_id = uid;

  return jsonb_build_object(
    'days', all_days,
    'best', (select best_streak from public.study_streak_summaries where user_id = uid),
    'current', current_run,
    'last', latest_day
  );
end;
$$;

revoke all on function public.sync_my_streak(date[], integer) from public, anon;
grant execute on function public.sync_my_streak(date[], integer) to authenticated;
comment on function public.sync_my_streak(date[], integer) is
  'Idempotently merges a signed-in user''s qualifying Lagos calendar days across devices and preserves their best streak.';

-- ===== End update 27 =====


-- ===== Begin update 30 =====
-- DxDrill update-30: privacy-conscious error reporting and admin incident review.
-- Run once in Supabase SQL Editor. Safe to run again.

create table if not exists public.error_reports (
  id bigint generated always as identity primary key,
  reference_code text not null check (reference_code ~ '^[A-Z]+(-[A-Z]+)?-[0-9]{3}$'),
  module text not null check (char_length(module) between 1 and 40),
  severity text not null check (severity in ('low','medium','high','critical')),
  user_message text not null check (char_length(user_message) between 1 and 240),
  description text not null default '' check (char_length(description) <= 800),
  technical_message text not null default '' check (char_length(technical_message) <= 240),
  context jsonb not null default '{}'::jsonb,
  device_key text not null check (char_length(device_key) between 1 and 80),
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

create or replace function public.submit_error_report(
  p_code text, p_module text, p_severity text, p_message text,
  p_description text default '', p_context jsonb default '{}'::jsonb, p_device text default ''
) returns jsonb language plpgsql security definer set search_path = public as $$
declare
  v_device text := left(regexp_replace(coalesce(p_device,''),'[^A-Za-z0-9_-]','','g'),80);
  v_count integer;
  v_id bigint;
begin
  if p_code !~ '^[A-Z]+(-[A-Z]+)?-[0-9]{3}$' or p_severity not in ('low','medium','high','critical')
     or char_length(coalesce(p_message,'')) not between 1 and 240
     or char_length(coalesce(p_description,'')) > 800
     or v_device = '' then raise exception 'invalid error report'; end if;
  select count(*) into v_count from public.error_reports
    where device_key=v_device and created_at > now() - interval '24 hours';
  if v_count >= 12 then raise exception 'report limit reached'; end if;
  insert into public.error_reports(reference_code,module,severity,user_message,description,technical_message,context,device_key,user_id)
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

-- ===== End update 30 =====


-- ===== Begin update 31 =====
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

-- ===== End update 31 =====


-- ===== Begin update 32 =====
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
    coalesce(i.settings->'open_registration' = 'true'::jsonb, false) as open_registration
  from public.institutions i
  where i.status = 'active'
    and coalesce(i.settings->'directory_visible' = 'true'::jsonb, false)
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
      and coalesce(i.settings->'directory_visible' = 'true'::jsonb, false)
      and coalesce(i.settings->'open_registration' = 'true'::jsonb, false)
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

-- ===== End update 32 =====


-- ===== Begin update 33 =====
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

-- ===== End update 33 =====


-- ===== Begin update 34 =====
-- DxDrill update 34: enforce score-reset safeguards inside the database.
-- Safe to run more than once. This does not remove accounts or institution memberships.

create or replace function public.admin_clear_points(p_id uuid) returns void
language plpgsql security definer set search_path = public as $$
declare
  target_is_admin boolean;
begin
  if not public.is_admin() then
    raise exception 'not allowed';
  end if;

  if p_id is null then
    raise exception 'member not found';
  end if;

  if p_id = auth.uid() then
    raise exception 'not allowed';
  end if;

  -- Lock the target profile while checking its role so a concurrent promotion
  -- to platform admin cannot race this destructive operation.
  select p.is_admin into target_is_admin
  from public.profiles p
  where p.id = p_id
  for update;

  if not found then
    raise exception 'member not found';
  end if;

  if coalesce(target_is_admin, false) then
    raise exception 'not allowed';
  end if;

  delete from public.answers where user_id = p_id;
  delete from public.tf_attempts where user_id = p_id;
end;
$$;

revoke all on function public.admin_clear_points(uuid) from public, anon;
grant execute on function public.admin_clear_points(uuid) to authenticated;

-- ===== End update 34 =====


-- ===== Begin update 35 =====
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

-- ===== End update 35 =====


-- ===== Begin update 36 =====
-- DxDrill update 36: admin-only content-editor directory for the structured library.
-- Additive and safe to re-run. Does not expose the editor assignment table directly.

create or replace function public.admin_list_library_content_editors()
returns table (
  user_id uuid,
  display_name text,
  email text,
  assigned_at timestamptz,
  revoked_at timestamptz
)
language plpgsql
security definer
stable
set search_path = public, auth
as $$
begin
  if auth.uid() is null or not public.is_admin() then
    raise exception 'not allowed' using errcode = '42501';
  end if;

  return query
    select e.user_id,
      coalesce(p.display_name, '')::text,
      coalesce(u.email, '')::text,
      e.assigned_at,
      e.revoked_at
    from public.library_content_editors e
    left join public.profiles p on p.id = e.user_id
    left join auth.users u on u.id = e.user_id
    where e.revoked_at is null
    order by e.assigned_at desc;
end
$$;

revoke all on function public.admin_list_library_content_editors()
  from public, anon;
grant execute on function public.admin_list_library_content_editors()
  to authenticated;

-- ===== End update 36 =====


-- ===== Begin update 37 =====
-- DxDrill update 37: keep facilitator-only library content out of learner reads.
-- Run after update-36.sql. Safe to re-run.
-- Editors retain access for authoring; ordinary learners cannot read facilitator notes/instructions.

begin;

drop policy if exists library_item_parts_read on public.library_item_parts;
create policy library_item_parts_read on public.library_item_parts
  for select to authenticated
  using (
    (status = 'published'
      and part_type <> 'instruction'
      and public.library_item_is_visible(item_id))
    or public.is_library_editor()
  );

drop policy if exists library_answers_read on public.library_answers;
create policy library_answers_read on public.library_answers
  for select to authenticated
  using (
    (status = 'published'
      and answer_kind <> 'facilitator_notes'
      and public.library_item_is_visible(item_id))
    or public.is_library_editor()
  );

comment on policy library_item_parts_read on public.library_item_parts is
  'Learners may read published non-facilitator parts of visible items; editors retain full access.';
comment on policy library_answers_read on public.library_answers is
  'Learners may read published proposed/model answers and official keys for visible items, but not facilitator notes; editors retain full access.';

commit;

-- ===== End update 37 =====


-- ===== Begin update 38 =====
-- DxDrill update 38: one-step, permission-safe library publication.
-- Atomic publication includes learner-safe source content. Facilitator content stays private.
-- Only independently approved practice derivatives are exposed by the catalogue.
-- Additive and safe to re-run.
create or replace function public.library_publish_collection(p_collection_id uuid)
returns jsonb language plpgsql security definer set search_path = public, auth as $$
declare v_collection public.library_collections%rowtype; v_items integer; v_answers integer; v_rubrics integer; v_parts integer;
begin
  if auth.uid() is null or not public.is_library_editor() then
    raise exception 'You do not have permission to publish library content.' using errcode = '42501';
  end if;
  select * into v_collection from public.library_collections where id=p_collection_id for update;
  if not found then raise exception 'Collection not found.'; end if;
  if v_collection.rights_status <> 'cleared' or v_collection.audience_scope <> 'all_authenticated'
     or nullif(trim(coalesce(v_collection.rights_basis,'')), '') is null then
    raise exception 'Sharing rights must be cleared by a platform admin before publication.';
  end if;
  if v_collection.status='archived' then raise exception 'Archived collections cannot be published.'; end if;
  select count(*) into v_items from public.library_items
    where collection_id=p_collection_id and status not in ('archived','rejected');
  if v_items=0 then raise exception 'Add at least one source item before publishing.'; end if;
  update public.library_items set status='published'
    where collection_id=p_collection_id and status in ('draft','pending_review');
  update public.library_answers a set status='published' from public.library_items i
    where a.item_id=i.id and i.collection_id=p_collection_id
      and a.answer_kind <> 'facilitator_notes' and a.status in ('draft','pending_review');
  update public.library_rubric_criteria r set status='published' from public.library_items i
    where r.item_id=i.id and i.collection_id=p_collection_id and r.status in ('draft','pending_review');
  update public.library_item_parts p set status='published' from public.library_items i
    where p.item_id=i.id and i.collection_id=p_collection_id
      and p.part_type <> 'instruction' and p.status in ('draft','pending_review');
  update public.library_collections set status='published', audience_scope='all_authenticated' where id=p_collection_id;
  select count(*) into v_answers from public.library_answers a join public.library_items i on i.id=a.item_id
    where i.collection_id=p_collection_id and a.status='published';
  select count(*) into v_rubrics from public.library_rubric_criteria r join public.library_items i on i.id=r.item_id
    where i.collection_id=p_collection_id and r.status='published';
  select count(*) into v_parts from public.library_item_parts p join public.library_items i on i.id=p.item_id
    where i.collection_id=p_collection_id and p.status='published';
  return jsonb_build_object('collection_id',p_collection_id,'source_items_published',v_items,
    'answers_published',v_answers,'rubric_criteria_published',v_rubrics,'case_parts_published',v_parts);
end $$;
revoke all on function public.library_publish_collection(uuid) from public, anon;
grant execute on function public.library_publish_collection(uuid) to authenticated;

-- ===== End update 38 =====


-- ===== Begin update 40 =====
-- DxDrill update 40: Learning Library revision review, audit history and visibility.
-- Apply after update-39.sql. Additive; preserves all existing content and live bank records.

create table if not exists public.library_audit_log (
 id uuid primary key default gen_random_uuid(),
 entity_type text not null check(entity_type in ('collection','item','part','answer','rubric')),
 entity_id uuid not null, action text not null,
 actor_id uuid references auth.users(id) on delete set null,
 before_data jsonb, after_data jsonb, note text,
 created_at timestamptz not null default now()
);
create index if not exists library_audit_entity_time on public.library_audit_log(entity_type,entity_id,created_at desc);
alter table public.library_audit_log enable row level security;
revoke all on public.library_audit_log from public,anon,authenticated;
grant select on public.library_audit_log to authenticated;
drop policy if exists library_audit_read on public.library_audit_log;
create policy library_audit_read on public.library_audit_log for select to authenticated using(public.is_library_editor());

create table if not exists public.library_revisions (
 id uuid primary key default gen_random_uuid(),
 entity_type text not null check(entity_type in ('collection','item','part','answer','rubric')),
 entity_id uuid not null, payload jsonb not null check(jsonb_typeof(payload)='object' and payload<>'{}'::jsonb),
 base_updated_at timestamptz not null,
 status text not null default 'pending_review' check(status in ('pending_review','approved','rejected','withdrawn')),
 created_by uuid references auth.users(id) on delete set null,
 reviewed_by uuid references auth.users(id) on delete set null,
 created_at timestamptz not null default now(), reviewed_at timestamptz, review_note text
);
create index if not exists library_revisions_queue on public.library_revisions(status,created_at desc);
create index if not exists library_revisions_entity on public.library_revisions(entity_type,entity_id,created_at desc);
alter table public.library_revisions enable row level security;
revoke all on public.library_revisions from public,anon,authenticated;
grant select on public.library_revisions to authenticated;
drop policy if exists library_revisions_read on public.library_revisions;
create policy library_revisions_read on public.library_revisions for select to authenticated using(public.is_library_editor());

create or replace function public.library_stage_revision(p_entity_type text,p_entity_id uuid,p_payload jsonb)
returns jsonb language plpgsql security definer set search_path=public,auth as $$
declare t text; allowed text[]; current_row jsonb; old_row jsonb; stamp timestamptz; st text;
 rev_id uuid; k text; set_sql text;
begin
 if auth.uid() is null or not public.is_library_editor() then raise exception 'Not authorised' using errcode='42501'; end if;
 if p_payload is null or jsonb_typeof(p_payload)<>'object' or p_payload='{}'::jsonb then raise exception 'No editable fields supplied'; end if;
 case p_entity_type
 when 'collection' then t:='library_collections'; allowed:=array['title','cohort_label','academic_year','session_label','sitting_date','subject_id','source_attribution','provenance_notes'];
 when 'item' then t:='library_items'; allowed:=array['sort_order','item_format','prompt','subject_id','topic_id','source_item_label'];
 when 'part' then t:='library_item_parts'; allowed:=array['sort_order','part_type','heading','body','reveal_order'];
 when 'answer' then t:='library_answers'; allowed:=array['answer_kind','body','source_attribution','author_label'];
 when 'rubric' then t:='library_rubric_criteria'; allowed:=array['sort_order','criterion','descriptor','marks'];
 else raise exception 'Unsupported content type'; end case;
 for k in select jsonb_object_keys(p_payload) loop
  if not k=any(allowed) then raise exception 'Field % is not editable',k; end if;
 end loop;
 execute format('select to_jsonb(x),x.updated_at,x.status from public.%I x where x.id=$1 for update',t) into current_row,stamp,st using p_entity_id;
 if current_row is null then raise exception 'Content not found'; end if;
 if st in ('archived','rejected') then raise exception 'Restore content before editing'; end if;
 if st='published' then
  insert into public.library_revisions(entity_type,entity_id,payload,base_updated_at,created_by) values(p_entity_type,p_entity_id,p_payload,stamp,auth.uid()) returning id into rev_id;
  insert into public.library_audit_log(entity_type,entity_id,action,actor_id,before_data,after_data) values(p_entity_type,p_entity_id,'revision_submitted',auth.uid(),current_row,p_payload);
  return jsonb_build_object('mode','revision','revision_id',rev_id,'status','pending_review');
 end if;
 old_row:=current_row;
 select string_agg(format('%I=(jsonb_populate_record(null::public.%I,$2)).%I',key,t,key),', ') into set_sql from jsonb_object_keys(p_payload) key;
 execute format('update public.%I set %s where id=$1',t,set_sql) using p_entity_id,p_payload;
 execute format('select to_jsonb(x) from public.%I x where x.id=$1',t) into current_row using p_entity_id;
 insert into public.library_audit_log(entity_type,entity_id,action,actor_id,before_data,after_data) values(p_entity_type,p_entity_id,'draft_edited',auth.uid(),old_row,current_row);
 return jsonb_build_object('mode','saved','status','draft');
end $$;

create or replace function public.library_review_revision(p_revision_id uuid,p_decision text,p_note text default null)
returns jsonb language plpgsql security definer set search_path=public,auth as $$
declare r public.library_revisions%rowtype; t text; before_row jsonb; after_row jsonb; stamp timestamptz; st text; set_sql text;
begin
 if auth.uid() is null or not public.is_library_editor() then raise exception 'Not authorised' using errcode='42501'; end if;
 if p_decision not in ('approve','reject') then raise exception 'Decision must be approve or reject'; end if;
 select * into r from public.library_revisions where id=p_revision_id for update;
 if not found or r.status<>'pending_review' then raise exception 'Revision is no longer pending'; end if;
 if r.created_by=auth.uid() and not public.is_admin() then raise exception 'A different editor must review this revision' using errcode='42501'; end if;
 t:=case r.entity_type when 'collection' then 'library_collections' when 'item' then 'library_items' when 'part' then 'library_item_parts' when 'answer' then 'library_answers' when 'rubric' then 'library_rubric_criteria' end;
 execute format('select to_jsonb(x),x.updated_at,x.status from public.%I x where x.id=$1 for update',t) into before_row,stamp,st using r.entity_id;
 if before_row is null then raise exception 'Original content no longer exists'; end if;
 if stamp is distinct from r.base_updated_at or st<>'published' then raise exception 'Published content changed; submit a fresh revision'; end if;
 after_row:=before_row;
 if p_decision='approve' then
  select string_agg(format('%I=(jsonb_populate_record(null::public.%I,$2)).%I',key,t,key),', ') into set_sql from jsonb_object_keys(r.payload) key;
  execute format('update public.%I set %s where id=$1',t,set_sql) using r.entity_id,r.payload;
  execute format('select to_jsonb(x) from public.%I x where x.id=$1',t) into after_row using r.entity_id;
 end if;
 update public.library_revisions set status=case when p_decision='approve' then 'approved' else 'rejected' end, reviewed_by=auth.uid(),reviewed_at=now(),review_note=nullif(trim(coalesce(p_note,'')),'') where id=p_revision_id;
 insert into public.library_audit_log(entity_type,entity_id,action,actor_id,before_data,after_data,note) values(r.entity_type,r.entity_id,'revision_'||p_decision,auth.uid(),before_row,after_row,p_note);
 return jsonb_build_object('revision_id',p_revision_id,'status',case when p_decision='approve' then 'approved' else 'rejected' end);
end $$;

create or replace function public.library_set_content_state(p_entity_type text,p_entity_id uuid,p_action text)
returns jsonb language plpgsql security definer set search_path=public,auth as $$
declare t text; before_row jsonb; after_row jsonb; old_status text; new_status text;
begin
 if auth.uid() is null or not public.is_library_editor() then raise exception 'Not authorised' using errcode='42501'; end if;
 if p_action not in ('unpublish','archive','restore') then raise exception 'Unsupported action'; end if;
 t:=case p_entity_type when 'collection' then 'library_collections' when 'item' then 'library_items' when 'part' then 'library_item_parts' when 'answer' then 'library_answers' when 'rubric' then 'library_rubric_criteria' end;
 if t is null then raise exception 'Unsupported content type'; end if;
 execute format('select to_jsonb(x),x.status from public.%I x where x.id=$1 for update',t) into before_row,old_status using p_entity_id;
 if before_row is null then raise exception 'Content not found'; end if;
 if p_action='archive' then new_status:='archived';
 elsif p_action='restore' then if old_status<>'archived' then raise exception 'Only archived content can be restored'; end if; new_status:='draft';
 else if old_status<>'published' then raise exception 'Only published content can be unpublished'; end if; new_status:='draft'; end if;
 execute format('update public.%I set status=$2 where id=$1',t) using p_entity_id,new_status;
 execute format('select to_jsonb(x) from public.%I x where x.id=$1',t) into after_row using p_entity_id;
 insert into public.library_audit_log(entity_type,entity_id,action,actor_id,before_data,after_data) values(p_entity_type,p_entity_id,p_action,auth.uid(),before_row,after_row);
 return jsonb_build_object('entity_type',p_entity_type,'entity_id',p_entity_id,'status',new_status);
end $$;

revoke all on function public.library_stage_revision(text,uuid,jsonb) from public,anon;
revoke all on function public.library_review_revision(uuid,text,text) from public,anon;
revoke all on function public.library_set_content_state(text,uuid,text) from public,anon;
grant execute on function public.library_stage_revision(text,uuid,jsonb) to authenticated;
grant execute on function public.library_review_revision(uuid,text,text) to authenticated;
grant execute on function public.library_set_content_state(text,uuid,text) to authenticated;

drop policy if exists library_collections_update on public.library_collections;
create policy library_collections_update on public.library_collections for update to authenticated using(public.is_library_editor() and status<>'published') with check(public.is_library_editor() and status<>'published');
drop policy if exists library_items_update on public.library_items;
create policy library_items_update on public.library_items for update to authenticated using(public.is_library_editor() and status<>'published') with check(public.is_library_editor() and status<>'published');

drop policy if exists library_item_parts_write on public.library_item_parts;
drop policy if exists library_item_parts_insert on public.library_item_parts;
drop policy if exists library_item_parts_update on public.library_item_parts;
drop policy if exists library_item_parts_delete on public.library_item_parts;
create policy library_item_parts_insert on public.library_item_parts for insert to authenticated with check(public.is_library_editor() and status='draft');
create policy library_item_parts_update on public.library_item_parts for update to authenticated using(public.is_library_editor() and status<>'published') with check(public.is_library_editor() and status<>'published');
create policy library_item_parts_delete on public.library_item_parts for delete to authenticated using(public.is_library_editor() and status<>'published');

drop policy if exists library_answers_write on public.library_answers;
drop policy if exists library_answers_insert on public.library_answers;
drop policy if exists library_answers_update on public.library_answers;
drop policy if exists library_answers_delete on public.library_answers;
create policy library_answers_insert on public.library_answers for insert to authenticated with check(public.is_library_editor() and status='draft');
create policy library_answers_update on public.library_answers for update to authenticated using(public.is_library_editor() and status<>'published') with check(public.is_library_editor() and status<>'published');
create policy library_answers_delete on public.library_answers for delete to authenticated using(public.is_library_editor() and status<>'published');

drop policy if exists library_rubric_write on public.library_rubric_criteria;
drop policy if exists library_rubric_insert on public.library_rubric_criteria;
drop policy if exists library_rubric_update on public.library_rubric_criteria;
drop policy if exists library_rubric_delete on public.library_rubric_criteria;
create policy library_rubric_insert on public.library_rubric_criteria for insert to authenticated with check(public.is_library_editor() and status='draft');
create policy library_rubric_update on public.library_rubric_criteria for update to authenticated using(public.is_library_editor() and status<>'published') with check(public.is_library_editor() and status<>'published');
create policy library_rubric_delete on public.library_rubric_criteria for delete to authenticated using(public.is_library_editor() and status<>'published');

-- ===== End update 40 =====


-- ===== Begin update 41 =====
-- DxDrill update 41: write T/F attempts through a narrowly scoped SECURITY DEFINER RPC.
-- This avoids depending on direct table privileges for PostgREST upsert while
-- preserving auth.uid() ownership checks, row constraints, the daily-limit trigger,
-- and duplicate protection. Run once in Supabase SQL Editor; safe to rerun.

begin;

create or replace function public.record_tf_attempts(p_rows jsonb)
returns integer
language plpgsql
security definer
set search_path = pg_catalog, public, pg_temp
as $$
declare
  inserted_count integer;
begin
  if auth.uid() is null then
    raise exception 'authentication required' using errcode = '42501';
  end if;

  if p_rows is null or jsonb_typeof(p_rows) <> 'array' then
    raise exception 'p_rows must be a JSON array' using errcode = '22023';
  end if;

  if jsonb_array_length(p_rows) > 100 then
    raise exception 'maximum 100 T/F attempts per request' using errcode = '22023';
  end if;

  insert into public.tf_attempts (
    user_id, attempt_id, stem_id, topic_id,
    answered_count, correct_count, total_count
  )
  select
    auth.uid(), x.attempt_id, x.stem_id, x.topic_id,
    x.answered_count, x.correct_count, x.total_count
  from jsonb_to_recordset(p_rows) as x(
    attempt_id text,
    stem_id text,
    topic_id text,
    answered_count smallint,
    correct_count smallint,
    total_count smallint
  )
  on conflict (user_id, attempt_id, stem_id) do nothing;

  get diagnostics inserted_count = row_count;
  return inserted_count;
end;
$$;

revoke all on function public.record_tf_attempts(jsonb) from public, anon;
grant execute on function public.record_tf_attempts(jsonb) to authenticated;

commit;

-- ===== End update 41 =====


-- ===== Study reminder additions (Daily Challenge + Brevo email) =====
-- Keep fresh installations aligned with update-29.sql and update-31.sql.
-- Optional alerts default off. No provider secrets belong in this file.
alter table public.study_reminder_preferences
  add column if not exists competition_reminders boolean not null default false;
alter table public.study_reminder_preferences
  add column if not exists email_enabled boolean not null default false;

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

comment on column public.study_reminder_preferences.competition_reminders is
  'Independent opt-in for Daily Challenge opening and closing Web Push alerts.';
comment on column public.study_reminder_preferences.email_enabled is
  'Independent opt-in for a daily practice reminder email, using the saved schedule and quiet hours.';
comment on table public.competition_reminder_deliveries is
  'Server-managed per-user, per-competition reminder deduplication log.';
comment on table public.study_email_reminder_deliveries is
  'Private server-managed deduplication log: one email reminder attempt per account and local calendar day.';

 
-- ===== Daily Challenge email reminder additions =====
alter table public.study_reminder_preferences
  add column if not exists competition_email_enabled boolean not null default false;
create table if not exists public.competition_email_reminder_deliveries (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  competition_id bigint not null references public.competitions(id) on delete cascade,
  reminder_type text not null check (reminder_type in ('competition_opening','competition_closing')),
  status text not null default 'queued' check (status in ('queued','sent','skipped','failed')),
  created_at timestamptz not null default now(), sent_at timestamptz, error_code text,
  unique (user_id, competition_id, reminder_type)
);
create index if not exists competition_email_reminder_deliveries_status
  on public.competition_email_reminder_deliveries(status, created_at);
alter table public.competition_email_reminder_deliveries enable row level security;
revoke all on public.competition_email_reminder_deliveries from public, anon, authenticated;
grant select, insert, update, delete on public.competition_email_reminder_deliveries to service_role;
grant usage, select on sequence public.competition_email_reminder_deliveries_id_seq to service_role;
comment on column public.study_reminder_preferences.competition_email_enabled is
  'Independent opt-in for Daily Challenge opening and unfinished closing email reminders.';
comment on table public.competition_email_reminder_deliveries is
  'Service-role-only deduplication log for Daily Challenge email reminders.';

-- ===== Begin update 47 =====
-- Service-role-only latest meaningful MCQ/T-F activity for adaptive reminders.
create or replace function public.reminder_latest_study_activity()
returns table (user_id uuid, last_activity_at timestamptz)
language sql
security definer
stable
set search_path = pg_catalog, public, pg_temp
as $$
  select activity.user_id, max(activity.created_at) as last_activity_at
  from (
    select a.user_id, a.created_at from public.answers a
    where a.created_at >= now() - interval '90 days'
    union all
    select t.user_id, t.created_at from public.tf_attempts t
    where t.created_at >= now() - interval '90 days'
  ) activity
  group by activity.user_id;
$$;
revoke all on function public.reminder_latest_study_activity() from public, anon, authenticated;
grant execute on function public.reminder_latest_study_activity() to service_role;
comment on function public.reminder_latest_study_activity() is
  'Service-role-only latest completed MCQ/T-F activity aggregate for adaptive study reminders.';
-- ===== End update 47 =====

-- ===== Begin update 49: Wrapped account creation date =====
-- DxDrill update-49: account tenure metadata for the playful Wrapped academic-age card.
-- Account creation date is returned only inside the authenticated user's own RPC response.
create or replace function public.my_wrapped_2026(p_map jsonb default '{}'::jsonb)
returns jsonb language sql security definer stable
set search_path = public, auth, pg_temp
as $$
with mcq as (
 select a.question_id::text question_id,a.correct,a.created_at,
 coalesce((select k.key from jsonb_each(coalesce(p_map,'{}'::jsonb)) k where k.value ? a.question_id::text limit 1),'Unmapped') topic_id
 from public.answers a where a.user_id=auth.uid()
 and a.created_at >= timestamptz '2026-01-01 00:00:00+00'
 and a.created_at < timestamptz '2027-01-01 00:00:00+00'
), tf as (
 select t.topic_id::text topic_id,t.answered_count,t.correct_count,t.created_at
 from public.tf_attempts t where t.user_id=auth.uid()
 and t.created_at >= timestamptz '2026-01-01 00:00:00+00'
 and t.created_at < timestamptz '2027-01-01 00:00:00+00'
), activity as (
 select created_at::date as activity_day from mcq union select created_at::date from tf
), topic_rows as (
 select topic_id,count(*)::integer responses,count(*) filter(where correct)::integer correct from mcq group by topic_id
 union all
 select topic_id,sum(answered_count)::integer,sum(correct_count)::integer from tf group by topic_id
), topic_totals as (
 select topic_id,sum(responses)::integer responses,sum(correct)::integer correct from topic_rows group by topic_id
), monthly as (
 select to_char(date_trunc('month',created_at),'YYYY-MM') as month_key,count(*)::integer as responses from mcq group by 1
 union all
 select to_char(date_trunc('month',created_at),'YYYY-MM') as month_key,sum(answered_count)::integer as responses from tf group by 1
), month_totals as (
 select month_key,sum(responses)::integer as responses from monthly group by month_key
)
select jsonb_build_object(
 'year',2026,'account_created_at',(select u.created_at from auth.users u where u.id=auth.uid()),
 'mcq_responses',(select count(*) from mcq),'mcq_correct',(select count(*) from mcq where correct),
 'unique_questions',(select count(distinct question_id) from mcq),
 'tf_responses',coalesce((select sum(answered_count) from tf),0),
 'tf_correct',coalesce((select sum(correct_count) from tf),0),
 'tf_stems',(select count(*) from tf),'active_days',(select count(*) from activity),
 'first_day',(select min(activity_day)::text from activity),'last_day',(select max(activity_day)::text from activity),
 'topics',coalesce((select jsonb_agg(jsonb_build_object('topic_id',topic_id,'responses',responses,'correct',correct) order by responses desc) from topic_totals),'[]'::jsonb),
 'months',coalesce((select jsonb_agg(jsonb_build_object('month',month_key,'responses',responses) order by month_key) from month_totals),'[]'::jsonb)
);
$$;
revoke all on function public.my_wrapped_2026(jsonb) from public,anon;
grant execute on function public.my_wrapped_2026(jsonb) to authenticated;
comment on function public.my_wrapped_2026(jsonb) is 'Private account-scoped 2026 learning recap including own account creation date.';
-- ===== End update 49 =====

-- ===== Begin update 50: Annual Wrapped feature switch =====
-- DxDrill update-50: admin-controlled Annual Wrapped visibility.
-- Safe to rerun. The existing site_features table and admin_set_feature RPC
-- are created in update-9 (and included in setup.sql).
insert into public.site_features (key, enabled)
values ('wrapped', true)
on conflict (key) do nothing;

comment on table public.site_features is
  'Admin-controlled feature visibility switches. Changes are managed by admin_set_feature().';
-- ===== End update 50 =====


-- DxDrill update-51: separate Academic Age leaderboard. Existing points and competition boards are untouched.
-- DxDrill update-51: separate Academic Age leaderboard.
-- Existing points and competition rankings are not modified.
create or replace function public.academic_age_leaderboard()
returns table(display_name text,class_id text,academic_age integer,age_title text,score_points bigint)
language sql security definer stable
set search_path=public,auth,pg_temp
as $$
with eligible as (
 select p.id,p.display_name,p.class_id,
 greatest(u.created_at,timestamptz '2025-12-22 00:00:00+00') as age_start
 from public.profiles p join auth.users u on u.id=p.id
 where coalesce(p.is_admin,false)=false and nullif(btrim(p.display_name),'') is not null
),
mcq_activity as (
 select e.id,count(a.id)::bigint as response_count from eligible e
 left join public.answers a on a.user_id=e.id
 and a.created_at>=timestamptz '2026-01-01 00:00:00+00'
 and a.created_at<timestamptz '2027-01-01 00:00:00+00'
 group by e.id
),
tf_activity as (
 select e.id,coalesce(sum(t.answered_count),0)::bigint as response_count from eligible e
 left join public.tf_attempts t on t.user_id=e.id
 and t.created_at>=timestamptz '2026-01-01 00:00:00+00'
 and t.created_at<timestamptz '2027-01-01 00:00:00+00'
 group by e.id
),
activity_dates as (
 select user_id,created_at::date as activity_date from public.answers
 where created_at>=timestamptz '2026-01-01 00:00:00+00'
 and created_at<timestamptz '2027-01-01 00:00:00+00'
 union
 select user_id,created_at::date as activity_date from public.tf_attempts
 where created_at>=timestamptz '2026-01-01 00:00:00+00'
 and created_at<timestamptz '2027-01-01 00:00:00+00'
),
active_days as (
 select e.id,count(distinct d.activity_date)::bigint as active_day_count
 from eligible e left join activity_dates d on d.user_id=e.id group by e.id
),
scored as (
 select e.display_name,e.class_id,
 (greatest(0,floor(extract(epoch from(now()-e.age_start))/86400))::bigint
 + floor((m.response_count+t.response_count)/25.0)::bigint*30
 + d.active_day_count*3) as points,
 greatest(0,floor(extract(epoch from(now()-e.age_start))/86400))::bigint as tenure_days
 from eligible e join mcq_activity m on m.id=e.id
 join tf_activity t on t.id=e.id join active_days d on d.id=e.id
),
aged as (
 select display_name,class_id,points,tenure_days,
 least(27,floor(points/365.0)::integer) as academic_age from scored
)
select display_name,class_id,academic_age,
 case when academic_age>=27 then 'The Living Textbook'
 when academic_age>=21 then 'The Academic Legend'
 when academic_age>=11 then 'The Senior Scholar'
 when academic_age>=6 then 'The Junior Clinician'
 when academic_age>=3 then 'The Growing Scholar'
 when academic_age>=1 then 'The Young Scholar'
 when tenure_days<=7 then 'The Newborn'
 when tenure_days<=30 then 'The Infant'
 else 'The Curious Learner' end as age_title,
 points as score_points
from aged order by academic_age desc,points desc,display_name asc limit 100;
$$;
revoke all on function public.academic_age_leaderboard() from public,anon;
grant execute on function public.academic_age_leaderboard() to authenticated;
comment on function public.academic_age_leaderboard() is
 'Separate 2026 Academic Age ranking; excludes admins and does not affect existing points or competition rankings.';

-- ===== Begin update 52 =====
-- DxDrill update 52: preserve timed-competition question integrity.
-- Bank edits/deletes must not change questions already assigned to attempts or
-- change the question pool while a competition is scheduled/open.
-- Also reject malformed answer indexes and harden competition/room SECURITY DEFINER search paths.
-- Safe to re-run.

begin;

-- Put pg_temp last for the SECURITY DEFINER competition and room functions.
-- Their public tables/functions are schema-qualified; this also prevents accidental
-- temporary-object shadowing if a future edit introduces an unqualified reference.
do $$
declare fn record;
begin
  for fn in
    select p.oid::regprocedure as signature
    from pg_proc p
    join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'public'
      and p.prosecdef
      and p.proname in (
        '_comp_tick','comp_state','comp_start','comp_answer','comp_leaderboard',
        'comp_class_board','comp_my_result','comp_review','admin_import_comp_questions',
        'admin_comp_bank','admin_delete_comp_pool','admin_create_competition',
        'admin_end_competition','admin_delete_competition',
        '_room_tick','room_state','room_join','room_answer','room_board',
        'room_class_board','_room_host','room_start','room_next','room_end',
        'admin_delete_room','admin_create_room','friend_create_room',
        'room_set_team','room_describe_done','room_void_team','room_team_board',
        'admin_create_team_room','room_screen','_describer',
        'admin_site_settings','admin_set_setting'
      )
  loop
    execute format('alter function %s set search_path to pg_catalog, public, pg_temp', fn.signature);
  end loop;
end $$;

-- The question bank is the source of truth for timed competitions. Once an
-- attempt references a question ID, its content/answer must remain immutable.
-- A pool is frozen while any scheduled/open competition can still draw from it.
create or replace function public.admin_import_comp_questions(p_items jsonb, p_pool text default 'general')
returns int
language plpgsql
security definer
set search_path = pg_catalog, public, pg_temp
as $$
declare
  it jsonb;
  n int := 0;
  opts text[];
  pl text := left(coalesce(nullif(trim(p_pool), ''), 'general'), 40);
  qid text;
  qtext text;
  answer_idx int;
  explanation text;
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  if p_items is null or jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items) > 300 then
    raise exception 'send an array of up to 300 questions';
  end if;

  perform pg_advisory_xact_lock(62026, 52);

  if exists (
    select 1 from public.competitions c
    where c.closes_at > now()
      and (c.pool is null or c.pool = pl)
  ) then
    raise exception 'This question pool is assigned to a scheduled or open competition. Wait until it closes before changing the pool.';
  end if;

  for it in select * from jsonb_array_elements(p_items) loop
    qid := left(trim(coalesce(it->>'id', '')), 60);
    qtext := it->>'q';
    answer_idx := (it->>'answer')::int;
    explanation := coalesce(it->>'explain', '');

    if qid = '' then raise exception 'Every question needs a non-empty ID'; end if;
    if qtext is null or char_length(qtext) not between 3 and 1000 then
      raise exception 'Question % must contain 3 to 1000 characters', qid;
    end if;
    if answer_idx not between 0 and 3 then raise exception 'Question % has an invalid answer index', qid; end if;
    if char_length(explanation) > 2000 then raise exception 'Explanation for % is too long', qid; end if;

    select array_agg(x) into opts from jsonb_array_elements_text(it->'options') as x;
    if opts is null or array_length(opts, 1) <> 4 then
      raise exception 'Question % needs exactly 4 options', qid;
    end if;

    if exists (
      select 1
      from public.competition_questions cq
      where cq.id = qid
        and (
          cq.pool is distinct from pl
          or cq.q is distinct from qtext
          or cq.options is distinct from opts
          or cq.answer is distinct from answer_idx
          or cq.explain is distinct from explanation
        )
    ) and exists (
      select 1 from public.competition_entries e where qid = any(e.qids)
    ) then
      raise exception 'Question ID % has already been used in a competition. Use a new ID so historical results remain accurate.', qid;
    end if;

    insert into public.competition_questions (id, pool, q, options, answer, explain)
      values (qid, pl, qtext, opts, answer_idx, explanation)
    on conflict (id) do update
      set pool = excluded.pool,
          q = excluded.q,
          options = excluded.options,
          answer = excluded.answer,
          explain = excluded.explain;

    n := n + 1;
  end loop;
  return n;
end $$;

create or replace function public.admin_delete_comp_pool(p_pool text)
returns int
language plpgsql
security definer
set search_path = pg_catalog, public, pg_temp
as $$
declare n int;
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  if nullif(trim(coalesce(p_pool, '')), '') is null then raise exception 'pool name required'; end if;

  perform pg_advisory_xact_lock(62026, 52);

  if exists (
    select 1 from public.competitions c
    where c.closes_at > now()
      and (c.pool is null or c.pool = p_pool)
  ) then
    raise exception 'This pool is assigned to a scheduled or open competition and cannot be deleted yet.';
  end if;

  if exists (
    select 1
    from public.competition_questions cq
    join public.competition_entries e on cq.id = any(e.qids)
    where cq.pool = p_pool
  ) then
    raise exception 'This pool contains questions used by past competition attempts. Keep it to preserve result reviews.';
  end if;

  delete from public.competition_questions where pool = p_pool;
  get diagnostics n = row_count;
  return n;
end $$;

-- Serialize question selection against bank imports/deletions. The entry stores
-- question IDs; the bank functions above then protect those IDs from mutation.
create or replace function public.comp_start(p_comp bigint)
returns table (state text, q_idx int, q_total int, q_text text, q_options text[], secs_left numeric)
language plpgsql
security definer
set search_path = pg_catalog, public, pg_temp
as $$
declare
  c public.competitions;
  ids text[];
begin
  if auth.uid() is null then raise exception 'not allowed'; end if;

  perform pg_advisory_xact_lock(62026, 52);

  select * into c from public.competitions where id = p_comp;
  if not found then raise exception 'competition not found'; end if;

  if exists (
    select 1 from public.competition_entries
    where competition_id = p_comp and user_id = auth.uid()
  ) then
    return query select * from public.comp_state(p_comp);
    return;
  end if;

  if now() < c.opens_at then raise exception 'not open yet'; end if;
  if now() + make_interval(secs => c.n_questions * c.seconds_per_q + 30) > c.closes_at then
    raise exception 'too late to start';
  end if;

  select array_agg(s.id order by s.rnd) into ids
  from (
    select cq.id, random() as rnd
    from public.competition_questions cq
    where c.pool is null or cq.pool = c.pool
    order by rnd
    limit c.n_questions
  ) s;

  if coalesce(array_length(ids, 1), 0) < c.n_questions then
    raise exception 'not enough questions';
  end if;

  insert into public.competition_entries (competition_id, user_id, qids, q_started_at, deadline_at)
    values (p_comp, auth.uid(), ids, now(), now() + make_interval(secs => c.seconds_per_q))
    on conflict do nothing;

  return query select * from public.comp_state(p_comp);
end $$;

create or replace function public.comp_answer(p_comp bigint, p_idx int, p_choice int)
returns table (state text, q_idx int, q_total int, q_text text, q_options text[], secs_left numeric)
language plpgsql
security definer
set search_path = pg_catalog, public, pg_temp
as $$
declare
  c public.competitions;
  e public.competition_entries;
  ans int;
  ok boolean;
  spent bigint;
begin
  if auth.uid() is null then raise exception 'not allowed'; end if;
  if p_choice not between -1 and 3 then raise exception 'invalid choice' using errcode = '22023'; end if;

  select * into c from public.competitions where id = p_comp;
  if not found then raise exception 'competition not found'; end if;

  select * into e from public.competition_entries
  where competition_id = p_comp and user_id = auth.uid();
  if not found then raise exception 'not started'; end if;

  perform public._comp_tick(e.id);
  select * into e from public.competition_entries where id = e.id for update;

  if e.finished_at is not null or p_idx <> e.current_idx then
    return query select * from public.comp_state(p_comp);
    return;
  end if;

  select cq.answer into ans
  from public.competition_questions cq
  where cq.id = e.qids[e.current_idx + 1];

  spent := least(
    c.seconds_per_q * 1000,
    greatest(0, (extract(epoch from (now() - e.q_started_at)) * 1000)::bigint)
  );
  ok := p_choice between 0 and 3
        and p_choice = ans
        and now() <= e.deadline_at + interval '1 second';

  insert into public.competition_answers (entry_id, idx, question_id, choice, correct, ms)
    values (e.id, e.current_idx, e.qids[e.current_idx + 1], p_choice, ok, spent);

  update public.competition_entries set
    score = score + case when ok then 1 else 0 end,
    total_ms = total_ms + spent,
    current_idx = current_idx + 1,
    finished_at = case when current_idx + 1 >= c.n_questions then now() else null end,
    q_started_at = now(),
    deadline_at = now() + make_interval(secs => c.seconds_per_q)
  where id = e.id;

  return query select * from public.comp_state(p_comp);
end $$;

-- Live-room answers are also server-marked; reject malformed choice indexes
-- rather than storing arbitrary integers as incorrect answers.
create or replace function public.room_answer(p_room bigint, p_idx int, p_choice int)
returns void
language plpgsql
security definer
set search_path = pg_catalog, public, pg_temp
as $$
declare
  r public.rooms;
  ans int;
  spent bigint;
  ok boolean;
  pts int;
begin
  if auth.uid() is null then raise exception 'not allowed'; end if;
  if p_choice not between 0 and 3 then raise exception 'invalid choice' using errcode = '22023'; end if;

  perform public._room_tick(p_room);
  select * into r from public.rooms where id = p_room;
  if not found or r.status <> 'question' or r.cur_idx <> p_idx then return; end if;
  if not exists (
    select 1 from public.room_players
    where room_id = p_room and user_id = auth.uid()
  ) then raise exception 'not in room'; end if;
  if now() < r.q_started_at then return; end if;
  if now() > r.q_started_at + make_interval(secs => r.seconds_per_q) + interval '1 second' then return; end if;

  select answer into ans
  from public.room_questions
  where room_id = p_room and idx = p_idx and kind = 'mcq';
  if not found then return; end if;

  spent := least(
    r.seconds_per_q * 1000,
    greatest(0, (extract(epoch from (now() - r.q_started_at)) * 1000)::bigint)
  );
  ok := p_choice = ans;
  pts := case when ok
    then 500 + round(500 * greatest(0, 1 - spent / (r.seconds_per_q * 1000.0)))::int
    else 0 end;

  insert into public.room_answers (room_id, idx, user_id, choice, correct, points, ms)
    values (p_room, p_idx, auth.uid(), p_choice, ok, pts, spent)
    on conflict do nothing;

  if found then
    update public.room_players set score = score + pts
    where room_id = p_room and user_id = auth.uid();
  end if;
end $$;

revoke all on function public.admin_import_comp_questions(jsonb, text),
  public.admin_delete_comp_pool(text), public.comp_start(bigint),
  public.comp_answer(bigint, integer, integer), public.room_answer(bigint, integer, integer)
from public, anon;
grant execute on function public.admin_import_comp_questions(jsonb, text),
  public.admin_delete_comp_pool(text), public.comp_start(bigint),
  public.comp_answer(bigint, integer, integer), public.room_answer(bigint, integer, integer)
to authenticated;

comment on function public.admin_import_comp_questions(jsonb, text) is
  'Admin-only competition bank import. Freezes active pools and protects question IDs already referenced by attempts.';
comment on function public.admin_delete_comp_pool(text) is
  'Admin-only competition pool deletion. Refuses to remove pools used by active or historical competitions.';
comment on function public.comp_start(bigint) is
  'Starts or resumes a server-timed competition under a bank lock; assigned question IDs are immutable.';
comment on function public.comp_answer(bigint, integer, integer) is
  'Server marks the answer, enforces the current index/deadline, and rejects malformed choice indexes.';
comment on function public.room_answer(bigint, integer, integer) is
  'Server marks a live-room answer and accepts only valid option indexes.';

commit;

-- ===== End update 52 =====

-- ===== Begin update 53 =====
-- DxDrill update 53: close remaining competition-bank and history edge cases.
-- Preserve option ordering, reject duplicate/malformed imports, serialize competition
-- creation with bank edits, and prevent deletion of competitions with attempt history.
-- Safe to re-run.

begin;

create or replace function public.admin_import_comp_questions(p_items jsonb, p_pool text default 'general')
returns int
language plpgsql
security definer
set search_path = pg_catalog, public, pg_temp
as $$
declare
  it jsonb;
  n int := 0;
  opts text[];
  raw_pool text := nullif(btrim(coalesce(p_pool, '')), '');
  pl text;
  qid text;
  qtext text;
  answer_idx int;
  explanation text;
  seen_ids text[] := array[]::text[];
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  if p_items is null or jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items) > 300 then
    raise exception 'send an array of up to 300 questions';
  end if;
  if raw_pool is not null and char_length(raw_pool) > 40 then
    raise exception 'pool name must be 40 characters or fewer';
  end if;
  pl := coalesce(raw_pool, 'general');

  perform pg_advisory_xact_lock(62026, 52);

  if exists (
    select 1 from public.competitions c
    where c.closes_at > now()
      and (c.pool is null or c.pool = pl)
  ) then
    raise exception 'This question pool is assigned to a scheduled or open competition. Wait until it closes before changing the pool.';
  end if;

  for it in select value from jsonb_array_elements(p_items) as rows(value) loop
    if jsonb_typeof(it) <> 'object' then
      raise exception 'Every imported question must be an object';
    end if;

    qid := left(btrim(coalesce(it->>'id', '')), 60);
    qtext := nullif(btrim(it->>'q'), '');
    answer_idx := nullif(it->>'answer', '')::int;
    explanation := coalesce(it->>'explain', '');

    if qid = '' then raise exception 'Every question needs a non-empty ID'; end if;
    if qid = any(seen_ids) then
      raise exception 'Question ID % appears more than once in this import', qid;
    end if;
    seen_ids := array_append(seen_ids, qid);

    if qtext is null or char_length(qtext) not between 3 and 1000 then
      raise exception 'Question % must contain 3 to 1000 characters', qid;
    end if;
    if answer_idx is null or answer_idx not between 0 and 3 then
      raise exception 'Question % has an invalid answer index', qid;
    end if;
    if char_length(explanation) > 2000 then
      raise exception 'Explanation for % is too long', qid;
    end if;

    if jsonb_typeof(it->'options') is distinct from 'array' then
      raise exception 'Question % needs an options array', qid;
    end if;
    if jsonb_array_length(it->'options') <> 4 then
      raise exception 'Question % needs exactly 4 options', qid;
    end if;
    if exists (
      select 1
      from jsonb_array_elements(it->'options') as option_row(value)
      where jsonb_typeof(value) is distinct from 'string'
    ) then
      raise exception 'Question % options must all be text', qid;
    end if;

    select array_agg(value order by ord)
      into opts
    from jsonb_array_elements_text(it->'options') with ordinality as option_row(value, ord);

    if opts is null or array_length(opts, 1) <> 4 then
      raise exception 'Question % needs exactly 4 options', qid;
    end if;
    if exists (select 1 from unnest(opts) as option_row(value) where nullif(btrim(value), '') is null) then
      raise exception 'Question % contains an empty option', qid;
    end if;
    if (select count(distinct value) from unnest(opts) as option_row(value)) <> 4 then
      raise exception 'Question % must have four distinct options', qid;
    end if;

    if exists (
      select 1
      from public.competition_questions cq
      where cq.id = qid
        and (
          cq.pool is distinct from pl
          or cq.q is distinct from qtext
          or cq.options is distinct from opts
          or cq.answer is distinct from answer_idx
          or cq.explain is distinct from explanation
        )
    ) and exists (
      select 1 from public.competition_entries e where qid = any(e.qids)
    ) then
      raise exception 'Question ID % has already been used in a competition. Use a new ID so historical results remain accurate.', qid;
    end if;

    insert into public.competition_questions (id, pool, q, options, answer, explain)
      values (qid, pl, qtext, opts, answer_idx, explanation)
    on conflict (id) do update
      set pool = excluded.pool,
          q = excluded.q,
          options = excluded.options,
          answer = excluded.answer,
          explain = excluded.explain;

    n := n + 1;
  end loop;
  return n;
end $$;

create or replace function public.admin_create_competition(
  p_name text,
  p_opens timestamptz,
  p_closes timestamptz,
  p_n int,
  p_sec int,
  p_pool text default null
)
returns bigint
language plpgsql
security definer
set search_path = pg_catalog, public, pg_temp
as $$
declare
  cid bigint;
  have int;
  competition_name text := btrim(coalesce(p_name, ''));
  pool_name text := nullif(btrim(coalesce(p_pool, '')), '');
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  if char_length(competition_name) not between 3 and 80 then
    raise exception 'competition name must contain 3 to 80 characters';
  end if;
  if p_opens is null or p_closes is null or p_closes <= p_opens then
    raise exception 'competition closing time must be after its opening time';
  end if;
  if p_n is null or p_n not between 1 and 100 then
    raise exception 'question count must be between 1 and 100';
  end if;
  if p_sec is null or p_sec not between 5 and 300 then
    raise exception 'seconds per question must be between 5 and 300';
  end if;
  if pool_name is not null and char_length(pool_name) > 40 then
    raise exception 'pool name must be 40 characters or fewer';
  end if;

  perform pg_advisory_xact_lock(62026, 52);

  select count(*) into have
  from public.competition_questions cq
  where pool_name is null or cq.pool = pool_name;

  if have < p_n then
    raise exception 'not enough questions in the bank (have %)', have;
  end if;

  insert into public.competitions (name, opens_at, closes_at, n_questions, seconds_per_q, pool)
    values (competition_name, p_opens, p_closes, p_n, p_sec, pool_name)
    returning id into cid;
  return cid;
end $$;

create or replace function public.admin_end_competition(p_id bigint)
returns void
language plpgsql
security definer
set search_path = pg_catalog, public, pg_temp
as $$
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  perform pg_advisory_xact_lock(62026, 52);
  update public.competitions
  set opens_at = least(opens_at, now() - interval '1 second'),
      closes_at = now()
  where id = p_id and closes_at > now();
end $$;

create or replace function public.admin_delete_competition(p_id bigint)
returns void
language plpgsql
security definer
set search_path = pg_catalog, public, pg_temp
as $$
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  perform pg_advisory_xact_lock(62026, 52);

  if exists (
    select 1 from public.competition_entries
    where competition_id = p_id
  ) then
    raise exception 'This competition has participant attempts. Keep it to preserve scores and answer reviews; end it instead of deleting it.';
  end if;

  delete from public.competitions where id = p_id;
end $$;

revoke all on function public.admin_import_comp_questions(jsonb, text),
  public.admin_create_competition(text, timestamptz, timestamptz, int, int, text),
  public.admin_end_competition(bigint),
  public.admin_delete_competition(bigint)
from public, anon;
grant execute on function public.admin_import_comp_questions(jsonb, text),
  public.admin_create_competition(text, timestamptz, timestamptz, int, int, text),
  public.admin_end_competition(bigint),
  public.admin_delete_competition(bigint)
to authenticated;

comment on function public.admin_import_comp_questions(jsonb, text) is
  'Admin-only import preserving option order; rejects duplicate IDs and malformed options, freezes active pools and protects used IDs.';
comment on function public.admin_create_competition(text, timestamptz, timestamptz, int, int, text) is
  'Creates a competition under the same advisory lock used by question-bank imports and deletion.';
comment on function public.admin_end_competition(bigint) is
  'Ends an active or scheduled competition immediately without deleting participant history.';
comment on function public.admin_delete_competition(bigint) is
  'Deletes only competitions with no participant attempts; preserves all historical results.';

commit;
-- ===== End update 53 =====

-- ===== Begin update 55 =====
begin;

-- Update 55: per-challenge answer-review policy and Daily Challenge participation analytics.
-- Existing competitions remain close-only because the new setting defaults to false.

alter table public.competitions
  add column if not exists review_while_open boolean not null default false;

-- Replace the six-argument creator with a seven-argument version. The final
-- argument is optional for API compatibility, and defaults to the safe policy.
drop function if exists public.admin_create_competition(text, timestamptz, timestamptz, int, int, text);

create function public.admin_create_competition(
  p_name text,
  p_opens timestamptz,
  p_closes timestamptz,
  p_n int,
  p_sec int,
  p_pool text default null,
  p_review_while_open boolean default false
)
returns bigint
language plpgsql
security definer
set search_path = pg_catalog, public, pg_temp
as $$
declare
  cid bigint;
  have int;
  competition_name text := btrim(coalesce(p_name, ''));
  pool_name text := nullif(btrim(coalesce(p_pool, '')), '');
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  if char_length(competition_name) not between 3 and 80 then
    raise exception 'competition name must contain 3 to 80 characters';
  end if;
  if p_opens is null or p_closes is null or p_closes <= p_opens then
    raise exception 'competition closing time must be after its opening time';
  end if;
  if p_n is null or p_n not between 1 and 100 then
    raise exception 'question count must be between 1 and 100';
  end if;
  if p_sec is null or p_sec not between 5 and 300 then
    raise exception 'seconds per question must be between 5 and 300';
  end if;
  if pool_name is not null and char_length(pool_name) > 40 then
    raise exception 'pool name must be 40 characters or fewer';
  end if;

  perform pg_advisory_xact_lock(62026, 52);

  select count(*) into have
  from public.competition_questions cq
  where pool_name is null or cq.pool = pool_name;

  if have < p_n then
    raise exception 'not enough questions in the bank (have %)', have;
  end if;

  insert into public.competitions
    (name, opens_at, closes_at, n_questions, seconds_per_q, pool, review_while_open)
  values
    (competition_name, p_opens, p_closes, p_n, p_sec, pool_name, coalesce(p_review_while_open, false))
  returning id into cid;
  return cid;
end $$;

revoke all on function public.admin_create_competition(text, timestamptz, timestamptz, int, int, text, boolean) from public, anon;
grant execute on function public.admin_create_competition(text, timestamptz, timestamptz, int, int, text, boolean) to authenticated;

-- Review is available after closing by default. If the admin explicitly opts
-- in, a student may review only their own completed attempt while it is open.
create or replace function public.comp_review(p_comp bigint)
returns table (idx int, q_text text, q_options text[], right_answer int, explain text, your_choice int, was_correct boolean)
language plpgsql security definer stable set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'not allowed'; end if;
  if not (
    public.is_admin()
    or exists (
      select 1 from public.competitions c
      where c.id = p_comp
        and (
          c.closes_at <= now()
          or (
            c.review_while_open
            and exists (
              select 1 from public.competition_entries e
              where e.competition_id = c.id
                and e.user_id = auth.uid()
                and e.finished_at is not null
            )
          )
        )
    )
  ) then raise exception 'results not open'; end if;
  return query
    select a.idx, cq.q, cq.options, cq.answer, cq.explain, a.choice, a.correct
    from public.competition_entries e
    join public.competition_answers a on a.entry_id = e.id
    join public.competition_questions cq on cq.id = a.question_id
    where e.competition_id = p_comp and e.user_id = auth.uid()
    order by a.idx;
end $$;

-- One row per Daily Challenge. Date is the challenge's opening date in Lagos.
-- Participants are unique entrants (the schema permits one attempt per user).
create or replace function public.admin_daily_challenge_analytics(p_days int default 90)
returns table (
  challenge_id bigint,
  challenge_name text,
  challenge_day date,
  participants bigint,
  completed bigint,
  completion_pct numeric,
  avg_score_pct numeric
)
language plpgsql security definer stable set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  return query
    select
      c.id,
      c.name,
      (c.opens_at at time zone 'Africa/Lagos')::date,
      count(e.id)::bigint,
      (count(e.id) filter (where e.finished_at is not null))::bigint,
      case when count(e.id) = 0 then 0::numeric
        else round(100.0 * (count(e.id) filter (where e.finished_at is not null)) / count(e.id), 1)
      end,
      case when (count(e.id) filter (where e.finished_at is not null)) = 0 then null::numeric
        else round(100.0 * avg(e.score::numeric / c.n_questions) filter (where e.finished_at is not null), 1)
      end
    from public.competitions c
    left join public.competition_entries e on e.competition_id = c.id
    where c.name ilike 'Daily Challenge:%'
      and c.opens_at >= now() - make_interval(days => least(greatest(coalesce(p_days, 90), 1), 730))
      and c.opens_at <= now()
    group by c.id, c.name, c.opens_at
    order by c.opens_at desc;
end $$;

revoke all on function public.admin_daily_challenge_analytics(int) from public, anon;
grant execute on function public.admin_daily_challenge_analytics(int) to authenticated;

comment on column public.competitions.review_while_open is
  'When true, each student may review their own answers immediately after finishing; otherwise review stays locked until the competition closes.';

notify pgrst, 'reload schema';


commit;

-- ===== End update 55 =====


-- ===== Begin update 56 =====
-- DxDrill update 56: safe admin editing for competition pools and scheduled challenges.
begin;

create or replace function public.admin_comp_pool_questions(p_pool text)
returns table (
  question_id text,
  question_text text,
  question_options text[],
  answer_index int,
  explanation text,
  used_in_attempt boolean,
  pool_locked boolean
)
language plpgsql
security definer
stable
set search_path = pg_catalog, public, pg_temp
as $$
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  if nullif(btrim(coalesce(p_pool, '')), '') is null then raise exception 'pool name required'; end if;
  return query
    select cq.id, cq.q, cq.options, cq.answer, cq.explain,
      exists(select 1 from public.competition_entries e where cq.id = any(e.qids)),
      exists(select 1 from public.competitions c where c.closes_at > now() and (c.pool is null or c.pool = p_pool))
    from public.competition_questions cq
    where cq.pool = p_pool
    order by cq.id;
end $$;

create or replace function public.admin_update_comp_question(
  p_id text, p_q text, p_options text[], p_answer int, p_explain text
)
returns void
language plpgsql
security definer
set search_path = pg_catalog, public, pg_temp
as $$
declare
  current_pool text;
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  if nullif(btrim(coalesce(p_id, '')), '') is null then raise exception 'question ID required'; end if;
  if nullif(btrim(coalesce(p_q, '')), '') is null or char_length(p_q) > 1000 then raise exception 'question must contain 1 to 1000 characters'; end if;
  if p_options is null or array_length(p_options, 1) <> 4 or
     exists(select 1 from unnest(p_options) x where nullif(btrim(x), '') is null) or
     (select count(distinct x) from unnest(p_options) x) <> 4 then
    raise exception 'provide exactly four distinct, non-empty options';
  end if;
  if p_answer not between 0 and 3 then raise exception 'invalid answer index'; end if;
  if char_length(coalesce(p_explain, '')) > 2000 then raise exception 'explanation is too long'; end if;

  perform pg_advisory_xact_lock(62026, 52);
  select cq.pool into current_pool from public.competition_questions cq where cq.id = p_id for update;
  if not found then raise exception 'question not found'; end if;
  if exists(select 1 from public.competitions c where c.closes_at > now() and (c.pool is null or c.pool = current_pool)) then
    raise exception 'This pool is assigned to a scheduled or open competition. Wait until it closes before editing.';
  end if;
  if exists(select 1 from public.competition_entries e where p_id = any(e.qids)) then
    raise exception 'This question has been used in an attempt. Create a new question ID to preserve historical results.';
  end if;
  update public.competition_questions
    set q = btrim(p_q), options = p_options, answer = p_answer, explain = coalesce(p_explain, '')
    where id = p_id;
end $$;

create or replace function public.admin_rename_comp_pool(p_old text, p_new text)
returns int
language plpgsql
security definer
set search_path = pg_catalog, public, pg_temp
as $$
declare n int;
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  if nullif(btrim(coalesce(p_old, '')), '') is null or nullif(btrim(coalesce(p_new, '')), '') is null then raise exception 'both pool names are required'; end if;
  if char_length(btrim(p_new)) > 40 then raise exception 'pool name must be 40 characters or fewer'; end if;
  if btrim(p_old) = btrim(p_new) then return 0; end if;
  perform pg_advisory_xact_lock(62026, 52);
  if exists(select 1 from public.competitions c where c.closes_at > now() and (c.pool is null or c.pool = btrim(p_old))) then
    raise exception 'This pool is assigned to a scheduled or open competition. Wait until it closes before renaming.';
  end if;
  if exists(select 1 from public.competition_questions where pool = btrim(p_new)) then
    raise exception 'A pool with that name already exists.';
  end if;
  update public.competition_questions set pool = btrim(p_new) where pool = btrim(p_old);
  get diagnostics n = row_count;
  if n = 0 then raise exception 'pool not found'; end if;
  return n;
end $$;

create or replace function public.admin_update_competition(
  p_id bigint,
  p_name text,
  p_opens timestamptz,
  p_closes timestamptz,
  p_n int,
  p_sec int,
  p_pool text,
  p_review_while_open boolean default false
)
returns void
language plpgsql
security definer
set search_path = pg_catalog, public, pg_temp
as $$
declare
  c public.competitions;
  have int;
  competition_name text := btrim(coalesce(p_name, ''));
  pool_name text := nullif(btrim(coalesce(p_pool, '')), '');
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  if char_length(competition_name) not between 3 and 80 then raise exception 'competition name must contain 3 to 80 characters'; end if;
  if p_opens is null or p_closes is null or p_closes <= p_opens or p_closes <= now() then raise exception 'choose valid future competition dates'; end if;
  if p_n is null or p_n not between 1 and 100 then raise exception 'question count must be between 1 and 100'; end if;
  if p_sec is null or p_sec not between 5 and 300 then raise exception 'seconds per question must be between 5 and 300'; end if;
  if pool_name is not null and char_length(pool_name) > 40 then raise exception 'pool name must be 40 characters or fewer'; end if;

  perform pg_advisory_xact_lock(62026, 52);
  select * into c from public.competitions where id = p_id for update;
  if not found then raise exception 'competition not found'; end if;
  if exists(select 1 from public.competition_entries where competition_id = p_id) then
    raise exception 'This competition already has attempts. Its question pool, timing and question count can no longer be edited.';
  end if;
  if c.closes_at <= now() then raise exception 'Closed competitions cannot be edited.'; end if;

  select count(*) into have from public.competition_questions cq where pool_name is null or cq.pool = pool_name;
  if have < p_n then raise exception 'not enough questions in the selected pool (have %)', have; end if;

  update public.competitions
    set name = competition_name, opens_at = p_opens, closes_at = p_closes,
        n_questions = p_n, seconds_per_q = p_sec, pool = pool_name,
        review_while_open = coalesce(p_review_while_open, false)
    where id = p_id;
end $$;

revoke all on function public.admin_comp_pool_questions(text),
  public.admin_update_comp_question(text, text, text[], int, text),
  public.admin_rename_comp_pool(text, text),
  public.admin_update_competition(bigint, text, timestamptz, timestamptz, int, int, text, boolean)
from public, anon;
grant execute on function public.admin_comp_pool_questions(text),
  public.admin_update_comp_question(text, text, text[], int, text),
  public.admin_rename_comp_pool(text, text),
  public.admin_update_competition(bigint, text, timestamptz, timestamptz, int, int, text, boolean)
to authenticated;

notify pgrst, 'reload schema';
commit;

-- ===== End update 56 =====


-- Begin update 57: multi-pool competitions and scalable pool management.
-- DxDrill update 57: multi-pool competitions and scalable pool management.
-- Existing competitions retain their original scope. A NULL pools value falls
-- back to the legacy pool column; both NULL means the whole bank.
begin;

alter table public.competitions
  add column if not exists pools text[];

update public.competitions
set pools = array[pool]
where pools is null and pool is not null;

alter table public.competitions
  drop constraint if exists competitions_pools_valid;
alter table public.competitions
  add constraint competitions_pools_valid
  check (
    pools is null
    or (
      cardinality(pools) between 1 and 100
      and array_position(pools, null) is null
      and array_position(pools, '') is null
      and array_position(pools, ' ') is null
    )
  );

-- Keep legacy single-pool RPC callers compatible: when an older client
-- changes only the original pool column, mirror that choice into the new array.
create or replace function public._sync_legacy_competition_pool()
returns trigger
language plpgsql
set search_path = pg_catalog, public, pg_temp
as $$
begin
  if tg_op = 'INSERT' then
    if new.pools is null and new.pool is not null then
      new.pools := array[new.pool];
    end if;
  elsif new.pool is distinct from old.pool
        and new.pools is not distinct from old.pools then
    new.pools := case when new.pool is null then null else array[new.pool] end;
  end if;
  return new;
end;
$$;

drop trigger if exists competitions_legacy_pool_sync on public.competitions;
create trigger competitions_legacy_pool_sync
before insert or update of pool, pools on public.competitions
for each row execute function public._sync_legacy_competition_pool();

-- Central guard: no question can be added to, removed from, moved between,
-- or edited within a pool currently assigned to a scheduled/open competition.
-- It complements the existing used-question protections and also covers every
-- pool in a multi-pool competition, not just the legacy primary pool.
create or replace function public._competition_pool_is_locked(p_pool text)
returns boolean
language sql
stable
security definer
set search_path = pg_catalog, public, pg_temp
as $$
  select exists (
    select 1
    from public.competitions c
    where c.closes_at > now()
      and (
        (c.pool is null and c.pools is null)
        or p_pool = any(coalesce(c.pools, array[c.pool]))
      )
  );
$$;

create or replace function public._guard_competition_question_pool()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, public, pg_temp
as $$
begin
  if tg_op = 'UPDATE' or tg_op = 'DELETE' then
    if public._competition_pool_is_locked(old.pool) then
      raise exception 'This question pool is assigned to a scheduled or open competition. Wait until it closes before changing the pool.';
    end if;
  end if;
  if tg_op = 'INSERT' or tg_op = 'UPDATE' then
    if public._competition_pool_is_locked(new.pool) then
      raise exception 'This question pool is assigned to a scheduled or open competition. Wait until it closes before changing the pool.';
    end if;
  end if;
  if tg_op = 'DELETE' then return old; end if;
  return new;
end;
$$;

drop trigger if exists competition_questions_pool_guard on public.competition_questions;
create trigger competition_questions_pool_guard
before insert or update or delete on public.competition_questions
for each row execute function public._guard_competition_question_pool();

-- The pool editor reports the true lock state for every member of a multi-pool
-- competition, not only the legacy primary pool.
create or replace function public.admin_comp_pool_questions(p_pool text)
returns table (
  question_id text,
  question_text text,
  question_options text[],
  answer_index int,
  explanation text,
  used_in_attempt boolean,
  pool_locked boolean
)
language plpgsql
security definer
stable
set search_path = pg_catalog, public, pg_temp
as $$
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  if nullif(btrim(coalesce(p_pool, '')), '') is null then raise exception 'pool name required'; end if;
  return query
    select cq.id, cq.q, cq.options, cq.answer, cq.explain,
      exists(select 1 from public.competition_entries e where cq.id = any(e.qids)),
      public._competition_pool_is_locked(p_pool)
    from public.competition_questions cq
    where cq.pool = p_pool
    order by cq.id;
end $$;

create or replace function public.comp_start(p_comp bigint)
returns table (state text, q_idx int, q_total int, q_text text, q_options text[], secs_left numeric)
language plpgsql
security definer
set search_path = pg_catalog, public, pg_temp
as $$
declare
  c public.competitions;
  ids text[];
begin
  if auth.uid() is null then raise exception 'not allowed'; end if;

  perform pg_advisory_xact_lock(62026, 52);

  select * into c from public.competitions where id = p_comp;
  if not found then raise exception 'competition not found'; end if;

  if exists (
    select 1 from public.competition_entries
    where competition_id = p_comp and user_id = auth.uid()
  ) then
    return query select * from public.comp_state(p_comp);
    return;
  end if;

  if now() < c.opens_at then raise exception 'not open yet'; end if;
  if now() + make_interval(secs => c.n_questions * c.seconds_per_q + 30) > c.closes_at then
    raise exception 'too late to start';
  end if;

  select array_agg(s.id order by s.rnd) into ids
  from (
    select cq.id, random() as rnd
    from public.competition_questions cq
    where (c.pool is null and c.pools is null)
       or cq.pool = any(coalesce(c.pools, array[c.pool]))
    order by rnd
    limit c.n_questions
  ) s;

  if coalesce(array_length(ids, 1), 0) < c.n_questions then
    raise exception 'not enough questions';
  end if;

  insert into public.competition_entries (competition_id, user_id, qids, q_started_at, deadline_at)
    values (p_comp, auth.uid(), ids, now(), now() + make_interval(secs => c.seconds_per_q))
    on conflict do nothing;

  return query select * from public.comp_state(p_comp);
end $$;

create or replace function public.admin_create_competition_multi(
  p_name text,
  p_opens timestamptz,
  p_closes timestamptz,
  p_n int,
  p_sec int,
  p_pools text[] default null,
  p_review_while_open boolean default false
)
returns bigint
language plpgsql
security definer
set search_path = pg_catalog, public, pg_temp
as $$
declare
  cid bigint;
  have int;
  competition_name text := btrim(coalesce(p_name, ''));
  pool_names text[];
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  if char_length(competition_name) not between 3 and 80 then
    raise exception 'competition name must contain 3 to 80 characters';
  end if;
  if p_opens is null or p_closes is null or p_closes <= p_opens then
    raise exception 'competition closing time must be after its opening time';
  end if;
  if p_n is null or p_n not between 1 and 100 then
    raise exception 'question count must be between 1 and 100';
  end if;
  if p_sec is null or p_sec not between 5 and 300 then
    raise exception 'seconds per question must be between 5 and 300';
  end if;
  if p_pools is not null and (
    cardinality(p_pools) > 100
    or exists(select 1 from unnest(p_pools) as u(pool_name) where nullif(btrim(pool_name), '') is null or char_length(btrim(pool_name)) > 40)
  ) then raise exception 'choose valid question pools'; end if;

  select array_agg(distinct btrim(pool_name) order by btrim(pool_name))
    into pool_names
  from unnest(coalesce(p_pools, array[]::text[])) as u(pool_name);
  if coalesce(cardinality(pool_names), 0) = 0 then pool_names := null; end if;

  perform pg_advisory_xact_lock(62026, 52);

  if pool_names is not null and exists (
    select 1 from unnest(pool_names) as u(pool_name)
    where not exists(select 1 from public.competition_questions cq where cq.pool = pool_name)
  ) then raise exception 'one or more selected question pools no longer exist'; end if;

  select count(*) into have
  from public.competition_questions cq
  where pool_names is null or cq.pool = any(pool_names);
  if have < p_n then
    raise exception 'not enough questions in the selected pools (have %)', have;
  end if;

  insert into public.competitions
    (name, opens_at, closes_at, n_questions, seconds_per_q, pool, pools, review_while_open)
  values
    (competition_name, p_opens, p_closes, p_n, p_sec,
     case when pool_names is null then null else pool_names[1] end,
     pool_names, coalesce(p_review_while_open, false))
  returning id into cid;
  return cid;
end $$;

create or replace function public.admin_update_competition_multi(
  p_id bigint,
  p_name text,
  p_opens timestamptz,
  p_closes timestamptz,
  p_n int,
  p_sec int,
  p_pools text[],
  p_review_while_open boolean default false
)
returns void
language plpgsql
security definer
set search_path = pg_catalog, public, pg_temp
as $$
declare
  c public.competitions;
  have int;
  competition_name text := btrim(coalesce(p_name, ''));
  pool_names text[];
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  if char_length(competition_name) not between 3 and 80 then raise exception 'competition name must contain 3 to 80 characters'; end if;
  if p_opens is null or p_closes is null or p_closes <= p_opens or p_closes <= now() then raise exception 'choose valid future competition dates'; end if;
  if p_n is null or p_n not between 1 and 100 then raise exception 'question count must be between 1 and 100'; end if;
  if p_sec is null or p_sec not between 5 and 300 then raise exception 'seconds per question must be between 5 and 300'; end if;
  if p_pools is not null and (
    cardinality(p_pools) > 100
    or exists(select 1 from unnest(p_pools) as u(pool_name) where nullif(btrim(pool_name), '') is null or char_length(btrim(pool_name)) > 40)
  ) then raise exception 'choose valid question pools'; end if;

  select array_agg(distinct btrim(pool_name) order by btrim(pool_name))
    into pool_names
  from unnest(coalesce(p_pools, array[]::text[])) as u(pool_name);
  if coalesce(cardinality(pool_names), 0) = 0 then pool_names := null; end if;

  perform pg_advisory_xact_lock(62026, 52);
  select * into c from public.competitions where id = p_id for update;
  if not found then raise exception 'competition not found'; end if;
  if exists(select 1 from public.competition_entries where competition_id = p_id) then
    raise exception 'This competition already has attempts. Its question pools, timing and question count can no longer be edited.';
  end if;
  if c.closes_at <= now() then raise exception 'Closed competitions cannot be edited.'; end if;

  if pool_names is not null and exists (
    select 1 from unnest(pool_names) as u(pool_name)
    where not exists(select 1 from public.competition_questions cq where cq.pool = pool_name)
  ) then raise exception 'one or more selected question pools no longer exist'; end if;

  select count(*) into have
  from public.competition_questions cq
  where pool_names is null or cq.pool = any(pool_names);
  if have < p_n then raise exception 'not enough questions in the selected pools (have %)', have; end if;

  update public.competitions
    set name = competition_name, opens_at = p_opens, closes_at = p_closes,
        n_questions = p_n, seconds_per_q = p_sec,
        pool = case when pool_names is null then null else pool_names[1] end,
        pools = pool_names,
        review_while_open = coalesce(p_review_while_open, false)
    where id = p_id;
end $$;

revoke all on function public._competition_pool_is_locked(text),
  public._guard_competition_question_pool(),
  public.admin_create_competition_multi(text, timestamptz, timestamptz, int, int, text[], boolean),
  public.admin_update_competition_multi(bigint, text, timestamptz, timestamptz, int, int, text[], boolean)
from public, anon;
grant execute on function public.admin_create_competition_multi(text, timestamptz, timestamptz, int, int, text[], boolean),
  public.admin_update_competition_multi(bigint, text, timestamptz, timestamptz, int, int, text[], boolean)
to authenticated;

comment on column public.competitions.pools is
  'Question pools used by this competition. NULL with pool NULL means the whole bank; NULL with pool set is a legacy single-pool competition.';

notify pgrst, 'reload schema';
commit;
-- End update 57.

-- ===== Begin update 58: year-selectable Annual Wrapped =====
-- DxDrill update-58: year-selectable account-scoped Annual Wrapped.
-- Account creation date is returned only inside the authenticated user's own RPC response.
create or replace function public.my_wrapped(p_year integer, p_map jsonb default '{}'::jsonb)
returns jsonb language plpgsql security definer stable
set search_path = public, auth, pg_temp
as $wrapped$
begin
 if p_year is null or p_year < 2026 or p_year > 2100 then raise exception 'unsupported Wrapped year'; end if;
 return (with mcq as (
 select a.question_id::text question_id,a.correct,a.created_at,
 coalesce((select k.key from jsonb_each(coalesce(p_map,'{}'::jsonb)) k where k.value ? a.question_id::text limit 1),'Unmapped') topic_id
 from public.answers a where a.user_id=auth.uid()
 and a.created_at >= make_timestamptz(p_year,1,1,0,0,0,'UTC')
 and a.created_at < make_timestamptz(p_year+1,1,1,0,0,0,'UTC')
), tf as (
 select t.topic_id::text topic_id,t.answered_count,t.correct_count,t.created_at
 from public.tf_attempts t where t.user_id=auth.uid()
 and t.created_at >= make_timestamptz(p_year,1,1,0,0,0,'UTC')
 and t.created_at < make_timestamptz(p_year+1,1,1,0,0,0,'UTC')
), activity as (
 select created_at::date as activity_day from mcq union select created_at::date from tf
), topic_rows as (
 select topic_id,count(*)::integer responses,count(*) filter(where correct)::integer correct from mcq group by topic_id
 union all
 select topic_id,sum(answered_count)::integer,sum(correct_count)::integer from tf group by topic_id
), topic_totals as (
 select topic_id,sum(responses)::integer responses,sum(correct)::integer correct from topic_rows group by topic_id
), monthly as (
 select to_char(date_trunc('month',created_at),'YYYY-MM') as month_key,count(*)::integer as responses from mcq group by 1
 union all
 select to_char(date_trunc('month',created_at),'YYYY-MM') as month_key,sum(answered_count)::integer as responses from tf group by 1
), month_totals as (
 select month_key,sum(responses)::integer as responses from monthly group by month_key
)
select jsonb_build_object(
 'year',p_year,'account_created_at',(select u.created_at from auth.users u where u.id=auth.uid()),
 'mcq_responses',(select count(*) from mcq),'mcq_correct',(select count(*) from mcq where correct),
 'unique_questions',(select count(distinct question_id) from mcq),
 'tf_responses',coalesce((select sum(answered_count) from tf),0),
 'tf_correct',coalesce((select sum(correct_count) from tf),0),
 'tf_stems',(select count(*) from tf),'active_days',(select count(*) from activity),
 'first_day',(select min(activity_day)::text from activity),'last_day',(select max(activity_day)::text from activity),
 'topics',coalesce((select jsonb_agg(jsonb_build_object('topic_id',topic_id,'responses',responses,'correct',correct) order by responses desc) from topic_totals),'[]'::jsonb),
 'months',coalesce((select jsonb_agg(jsonb_build_object('month',month_key,'responses',responses) order by month_key) from month_totals),'[]'::jsonb)
) );
end;
$wrapped$;
revoke all on function public.my_wrapped(integer,jsonb) from public,anon;
grant execute on function public.my_wrapped(integer,jsonb) to authenticated;
comment on function public.my_wrapped(integer,jsonb) is 'Private account-scoped annual learning recap for the requested year, including own account creation date.';

-- Admin-selected year, independent of the visibility switch.
insert into public.site_settings (key,val) values ('wrapped_year',extract(year from now())::int)
on conflict (key) do nothing;

create or replace function public.wrapped_current_year()
returns integer language sql security definer stable
set search_path=public,auth,pg_temp
as $year$
 select coalesce((select s.val from public.site_settings s where s.key='wrapped_year'),extract(year from now())::int)
$year$;
revoke all on function public.wrapped_current_year() from public;
grant execute on function public.wrapped_current_year() to anon,authenticated;

create or replace function public.admin_set_setting(p_key text, p_val int) returns void
language plpgsql security definer set search_path=public as $setting$
begin
 if not public.is_admin() then raise exception 'not allowed'; end if;
 if p_key in ('friend_max_players','friend_active_rooms','friend_rooms_per_day') then
   update public.site_settings set val=greatest(1,least(coalesce(p_val,1),case when p_key='friend_max_players' then 150 else 500 end)) where key=p_key;
 elsif p_key='wrapped_year' then
   if p_val < 2026 or p_val > 2100 then raise exception 'Wrapped year must be between 2026 and 2100'; end if;
   insert into public.site_settings(key,val) values ('wrapped_year',p_val)
   on conflict(key) do update set val=excluded.val;
 else
   raise exception 'unknown setting';
 end if;
end $setting$;

notify pgrst, 'reload schema';
-- ===== End update 58 =====
