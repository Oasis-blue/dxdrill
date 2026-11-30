-- DxDrill update 41: write T/F attempts through a narrowly scoped SECURITY DEFINER RPC.
-- This avoids depending on direct table privileges for PostgREST upsert while
-- preserving auth.uid() ownership checks, row constraints, the daily-limit trigger,
-- and duplicate protection. Run once in Supabase SQL Editor; safe to rerun.

begin;

create or replace function public.record_tf_attempts(p_rows jsonb)
returns integer
language plpgsql
security definer
set search_path = public, pg_temp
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
