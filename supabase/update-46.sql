-- DxDrill update-46: grant the announcement Edge Function's service role
-- the minimum table privileges required for delivery claims and status updates.
-- RLS remains enabled; service_role bypasses RLS but still needs SQL privileges.
grant select, insert, update
on table public.tester_announcement_deliveries
to service_role;
