-- DxDrill update-50: admin-controlled Annual Wrapped visibility.
-- Safe to rerun. The existing site_features table and admin_set_feature RPC
-- are created in update-9 (and included in setup.sql).
insert into public.site_features (key, enabled)
values ('wrapped', true)
on conflict (key) do nothing;

comment on table public.site_features is
  'Admin-controlled feature visibility switches. Changes are managed by admin_set_feature().';
