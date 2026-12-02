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
