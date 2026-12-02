-- DxDrill update-51: separate Academic Age leaderboard. Existing points and competition boards are untouched.
create or replace function public.academic_age_leaderboard()
returns table(display_name text,class_id text,academic_age integer,age_title text,score_points bigint)
language sql security definer stable set search_path=public,auth,pg_temp as $$
with eligible as (select p.id,p.display_name,p.class_id,greatest(u.created_at,timestamptz '2025-12-22 00:00:00+00') age_start from public.profiles p join auth.users u on u.id=p.id where coalesce(p.is_admin,false)=false and nullif(btrim(p.display_name),'') is not null),
mcq as (select e.id,count(a.id)::bigint n from eligible e left join public.answers a on a.user_id=e.id and a.created_at>=timestamptz '2026-01-01 00:00:00+00' and a.created_at<timestamptz '2027-01-01 00:00:00+00' group by e.id),
tf as (select e.id,coalesce(sum(t.answered_count),0)::bigint n from eligible e left join public.tf_attempts t on t.user_id=e.id and t.created_at>=timestamptz '2026-01-01 00:00:00+00' and t.created_at<timestamptz '2027-01-01 00:00:00+00' group by e.id),
days as (select e.id,count(distinct d.day)::bigint n from eligible e left join (select user_id,created_at::date day from public.answers where created_at>=timestamptz '2026-01-01 00:00:00+00' and created_at<timestamptz '2027-01-01 00:00:00+00' union select user_id,created_at::date from public.tf_attempts where created_at>=timestamptz '2026-01-01 00:00:00+00' and created_at<timestamptz '2027-01-01 00:00:00+00') d on d.user_id=e.id group by e.id),
scored as (select e.display_name,e.class_id, (greatest(0,floor(extract(epoch from(now()-e.age_start))/86400)) + floor((m.n+t.n)/25.0)*30 + d.n*3)::bigint points from eligible e join mcq m on m.id=e.id join tf t on t.id=e.id join days d on d.id=e.id)
select display_name,class_id,least(27,floor(points/365.0)::integer),case when floor(points/365.0)>=27 then 'The Living Textbook' when floor(points/365.0)>=21 then 'The Academic Legend' when floor(points/365.0)>=11 then 'The Senior Scholar' when floor(points/365.0)>=6 then 'The Junior Clinician' when floor(points/365.0)>=3 then 'The Growing Scholar' when floor(points/365.0)>=1 then 'The Young Scholar' else 'The Curious Learner' end,points from scored order by 3 desc,5 desc,1 asc limit 100;
$$;
revoke all on function public.academic_age_leaderboard() from public,anon;
grant execute on function public.academic_age_leaderboard() to authenticated;
