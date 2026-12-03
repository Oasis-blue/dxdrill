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
