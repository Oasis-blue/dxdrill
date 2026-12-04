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
