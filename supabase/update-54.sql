-- Update 54: let students see only their own completed result and answer review
-- while a competition is still open. Public/class leaderboards remain locked
-- until the competition closes.

create or replace function public.comp_my_provisional_result(p_comp bigint)
returns table (score int, q_total int, total_ms bigint)
language plpgsql security definer stable set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'not allowed'; end if;
  return query
    select e.score, c.n_questions, e.total_ms
    from public.competition_entries e
    join public.competitions c on c.id = e.competition_id
    where e.competition_id = p_comp
      and e.user_id = auth.uid()
      and e.finished_at is not null
      and (public.is_admin() or c.closes_at > now());
end $$;

create or replace function public.comp_review(p_comp bigint)
returns table (idx int, q_text text, q_options text[], right_answer int, explain text, your_choice int, was_correct boolean)
language plpgsql security definer stable set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'not allowed'; end if;
  if not (
    public.is_admin()
    or exists (select 1 from public.competitions where id = p_comp and closes_at <= now())
    or exists (
      select 1 from public.competition_entries e
      where e.competition_id = p_comp
        and e.user_id = auth.uid()
        and e.finished_at is not null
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

revoke all on function public.comp_my_provisional_result(bigint) from public;
grant execute on function public.comp_my_provisional_result(bigint) to authenticated;
