-- Run once in Supabase SQL Editor. Provision the shared account first.
create table public.household_state (
 owner_id uuid primary key references auth.users(id) on delete cascade,
 payload jsonb not null check (jsonb_typeof(payload) = 'object'),
 revision bigint not null default 0 check (revision >= 0),
 updated_at timestamptz not null default now()
);
alter table public.household_state enable row level security;
revoke all on public.household_state from anon, authenticated;
grant select, insert, update on public.household_state to authenticated;
create policy own_read on public.household_state for select to authenticated using (owner_id = (select auth.uid()));
create policy own_insert on public.household_state for insert to authenticated with check (owner_id = (select auth.uid()));
create policy own_update on public.household_state for update to authenticated using (owner_id = (select auth.uid())) with check (owner_id = (select auth.uid()));
