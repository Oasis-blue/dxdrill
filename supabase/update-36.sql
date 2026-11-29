-- DxDrill update 36: admin-only content-editor directory for the structured library.
-- Additive and safe to re-run. Does not expose the editor assignment table directly.

create or replace function public.admin_list_library_content_editors()
returns table (
  user_id uuid,
  display_name text,
  email text,
  assigned_at timestamptz,
  revoked_at timestamptz
)
language plpgsql
security definer
stable
set search_path = public, auth
as $$
begin
  if auth.uid() is null or not public.is_admin() then
    raise exception 'not allowed' using errcode = '42501';
  end if;

  return query
    select e.user_id,
      coalesce(p.display_name, '')::text,
      coalesce(u.email, '')::text,
      e.assigned_at,
      e.revoked_at
    from public.library_content_editors e
    left join public.profiles p on p.id = e.user_id
    left join auth.users u on u.id = e.user_id
    where e.revoked_at is null
    order by e.assigned_at desc;
end
$$;

revoke all on function public.admin_list_library_content_editors()
  from public, anon;
grant execute on function public.admin_list_library_content_editors()
  to authenticated;
