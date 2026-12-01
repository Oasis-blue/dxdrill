-- DxDrill update 42: idempotent MCQ attempt syncing.
-- Additive only. Existing answer rows and old clients remain compatible:
-- attempt_id is nullable, so legacy direct inserts continue to work.
-- Apply this migration before deploying the matching MCQ sync client.
-- Safe to re-run.

begin;

alter table public.answers
  add column if not exists attempt_id text;

do $$
begin
  alter table public.answers
    add constraint answers_attempt_id_length
    check (attempt_id is null or char_length(attempt_id) between 8 and 80)
    not valid;
exception when duplicate_object then null;
end $$;

create unique index if not exists answers_user_attempt_unique
  on public.answers (user_id, attempt_id)
  where attempt_id is not null;

create or replace function public.record_mcq_attempts(p_rows jsonb)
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
$$;

revoke all on function public.record_mcq_attempts(jsonb) from public, anon;
grant execute on function public.record_mcq_attempts(jsonb) to authenticated;

commit;
