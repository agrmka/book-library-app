-- Fix (Dec 9): the project was created without automatic API grants, so the
-- helper functions (which use the service role) could not read admin_members.
-- Paste into Supabase > SQL Editor > New query, then Run. Safe to run twice.
grant usage on schema public to service_role;
grant all on all tables in schema public to service_role;
grant all on all sequences in schema public to service_role;
grant execute on all functions in schema public to service_role;
alter default privileges in schema public grant all on tables to service_role;
alter default privileges in schema public grant all on sequences to service_role;
