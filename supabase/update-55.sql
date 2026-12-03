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
      and c.opens_at >= now() - make_interval(days => least(greatest(coalesce(p_days, 90), 1), 730))\n      and c.opens_at <= now()
    group by c.id, c.name, c.opens_at
    order by c.opens_at desc;
end $$;

revoke all on function public.admin_daily_challenge_analytics(int) from public, anon;
grant execute on function public.admin_daily_challenge_analytics(int) to authenticated;

comment on column public.competitions.review_while_open is
  'When true, each student may review their own answers immediately after finishing; otherwise review stays locked until the competition closes.';
\nnotify pgrst, 'reload schema';\n

commit;
