-- DxDrill update 34: enforce score-reset safeguards inside the database.
-- Safe to run more than once. This does not remove accounts or institution memberships.

create or replace function public.admin_clear_points(p_id uuid) returns void
language plpgsql security definer set search_path = public as $$
declare
  target_is_admin boolean;
begin
  if not public.is_admin() then
    raise exception 'not allowed';
  end if;

  if p_id is null then
    raise exception 'member not found';
  end if;

  if p_id = auth.uid() then
    raise exception 'not allowed';
  end if;

  -- Lock the target profile while checking its role so a concurrent promotion
  -- to platform admin cannot race this destructive operation.
  select p.is_admin into target_is_admin
  from public.profiles p
  where p.id = p_id
  for update;

  if not found then
    raise exception 'member not found';
  end if;

  if coalesce(target_is_admin, false) then
    raise exception 'not allowed';
  end if;

  delete from public.answers where user_id = p_id;
  delete from public.tf_attempts where user_id = p_id;
end;
$$;

revoke all on function public.admin_clear_points(uuid) from public, anon;
grant execute on function public.admin_clear_points(uuid) to authenticated;
