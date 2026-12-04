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
