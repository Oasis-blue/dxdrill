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
