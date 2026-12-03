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
