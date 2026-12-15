begin;
-- Keep household_state as revision lock and untouched legacy backup after migration.
create table if not exists public.finance_migrated(owner_id uuid primary key references auth.users on delete cascade);
create table if not exists public.finance_categories(owner_id uuid references auth.users on delete cascade, name text, settings jsonb not null, primary key(owner_id,name));
create table if not exists public.finance_transactions(owner_id uuid references auth.users on delete cascade, id text, booking_date date not null, position bigint not null, amount bigint not null, category text not null, subcategory text not null default '', raw jsonb not null, fixed boolean not null, primary key(owner_id,id));
create table if not exists public.finance_rules(owner_id uuid references auth.users on delete cascade, rule_key text, rule jsonb not null, primary key(owner_id,rule_key));
create table if not exists public.finance_history(owner_id uuid references auth.users on delete cascade, transaction_id text not null, changed_at timestamptz not null default now(), old_class jsonb not null, new_class jsonb not null);
do $$ declare t text; begin foreach t in array array['finance_migrated','finance_categories','finance_transactions','finance_rules','finance_history'] loop
 execute format('alter table public.%I enable row level security',t);
 execute format('revoke all on public.%I from anon, authenticated',t);
 execute format('grant select on public.%I to authenticated',t);
 execute format('drop policy if exists own_read on public.%I',t);
 execute format('create policy own_read on public.%I for select to authenticated using (owner_id = (select auth.uid()))',t);
 end loop; end $$;
create or replace function public.finance_write(p_payload jsonb,p_revision bigint) returns bigint language plpgsql security definer set search_path = '' as $$
declare u uuid := auth.uid(); r bigint; x jsonb;
begin
 if u is null then raise exception 'Niet aangemeld'; end if;
 select revision into r from public.household_state where owner_id=u for update;
 if r is null or r<>p_revision then raise exception 'Conflict: herlaad de administratie'; end if;
 if jsonb_typeof(p_payload->'transactions') is distinct from 'array' or jsonb_typeof(p_payload->'budgets') is distinct from 'array' or jsonb_typeof(p_payload->'rules') is distinct from 'object' then raise exception 'Ongeldige administratie'; end if;
 insert into public.finance_history(owner_id,transaction_id,old_class,new_class)
 select u,t.id,jsonb_build_array(t.category,t.subcategory,t.fixed),jsonb_build_array(j->>'category',coalesce(j->>'subcategory',''),(j->>'fixed')::boolean)
 from public.finance_transactions t join jsonb_array_elements(p_payload->'transactions') j on t.id=j->>'id' where t.owner_id=u and jsonb_build_array(t.category,t.subcategory,t.fixed) is distinct from jsonb_build_array(j->>'category',coalesce(j->>'subcategory',''),(j->>'fixed')::boolean);
 -- Reject deletion or changes to original bank fields. Classification alone is editable.
 if exists(select 1 from public.finance_transactions t where t.owner_id=u and not exists(select 1 from jsonb_array_elements(p_payload->'transactions') j where j->>'id'=t.id and (j - array['category','subcategory','fixed','reason'])=t.raw)) then raise exception 'Originele transacties mogen niet worden verwijderd of gewijzigd'; end if;
 delete from public.finance_categories where owner_id=u;
 insert into public.finance_categories select u,j->>'name',j-'name' from jsonb_array_elements(p_payload->'budgets') j;
 insert into public.finance_transactions(owner_id,id,booking_date,position,amount,category,subcategory,raw,fixed)
 select u,j->>'id',(j->>'date')::date,ord,(j->>'amount')::bigint,coalesce(j->>'category',''),coalesce(j->>'subcategory',''),j-array['category','subcategory','fixed','reason'],coalesce((j->>'fixed')::boolean,false) from jsonb_array_elements(p_payload->'transactions') with ordinality as a(j,ord)
 on conflict(owner_id,id) do update set position=excluded.position,category=excluded.category,subcategory=excluded.subcategory,fixed=excluded.fixed;
 delete from public.finance_rules where owner_id=u;
 insert into public.finance_rules select u,key,value from jsonb_each(p_payload->'rules');
 insert into public.finance_migrated values(u) on conflict do nothing;
 update public.household_state set revision=r+1,updated_at=now() where owner_id=u;
 return r+1;
end $$;
create or replace function public.finance_read(p_initial jsonb) returns jsonb language plpgsql security definer set search_path = '' as $$
declare u uuid:=auth.uid(); r bigint; p jsonb;
begin
 if u is null then raise exception 'Niet aangemeld'; end if;
 insert into public.household_state(owner_id,payload) values(u,p_initial) on conflict do nothing;
 select revision,payload into r,p from public.household_state where owner_id=u for update;
 if not exists(select 1 from public.finance_migrated where owner_id=u) then r:=public.finance_write(p,r); end if;
 select jsonb_build_object('budgets',coalesce((select jsonb_agg(settings||jsonb_build_object('name',name) order by name) from public.finance_categories where owner_id=u),'[]'::jsonb),'transactions',coalesce((select jsonb_agg(raw||jsonb_build_object('category',category,'subcategory',subcategory,'fixed',fixed) order by position) from public.finance_transactions where owner_id=u),'[]'::jsonb),'rules',coalesce((select jsonb_object_agg(rule_key,rule) from public.finance_rules where owner_id=u),'{}'::jsonb)) into p;
 return jsonb_build_object('payload',p,'revision',r);
end $$;
revoke all on function public.finance_read(jsonb),public.finance_write(jsonb,bigint) from public,anon;
grant execute on function public.finance_read(jsonb),public.finance_write(jsonb,bigint) to authenticated;
-- Disable obsolete client writes after migration; v0.2 can no longer save.
revoke insert,update on public.household_state from authenticated;
commit;
