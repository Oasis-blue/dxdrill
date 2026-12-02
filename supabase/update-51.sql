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
