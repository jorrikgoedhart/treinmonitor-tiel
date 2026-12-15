begin;
alter table public.finance_transactions add column if not exists kind text not null default '';
alter table public.finance_transactions add column if not exists linked_id text not null default '';
create table if not exists public.finance_settings(owner_id uuid primary key references auth.users on delete cascade, accounts jsonb not null default '[]'::jsonb);
create table if not exists public.finance_reset_backup(owner_id uuid references auth.users on delete cascade, revision bigint, created_at timestamptz not null default now(), snapshot jsonb not null, history jsonb not null, primary key(owner_id,revision));
alter table public.finance_settings enable row level security;
alter table public.finance_reset_backup enable row level security;
revoke all on public.finance_settings,public.finance_reset_backup from public,anon,authenticated;
grant select on public.finance_settings,public.finance_reset_backup to authenticated;
drop policy if exists own_read on public.finance_settings;
create policy own_read on public.finance_settings for select to authenticated using (owner_id=(select auth.uid()));
drop policy if exists own_read on public.finance_reset_backup;
create policy own_read on public.finance_reset_backup for select to authenticated using (owner_id=(select auth.uid()));
create or replace function public.finance_write(p_payload jsonb,p_revision bigint) returns bigint language plpgsql security definer set search_path = '' as $$
declare u uuid := auth.uid(); r bigint; x jsonb;
begin
 if u is null then raise exception 'Niet aangemeld'; end if;
 select revision into r from public.household_state where owner_id=u for update;
 if r is null or r<>p_revision then raise exception 'Conflict: herlaad de administratie'; end if;
 if jsonb_typeof(p_payload->'accounts') is distinct from 'array' and exists(select 1 from public.finance_migrated where owner_id=u) then raise exception 'Update naar v0.4.4 vereist'; end if;
 if jsonb_typeof(p_payload->'transactions') is distinct from 'array' or jsonb_typeof(p_payload->'budgets') is distinct from 'array' or jsonb_typeof(p_payload->'rules') is distinct from 'object' then raise exception 'Ongeldige administratie'; end if;
 insert into public.finance_history(owner_id,transaction_id,old_class,new_class)
 select u,t.id,jsonb_build_array(t.category,t.subcategory,t.fixed,t.kind,t.linked_id),jsonb_build_array(j->>'category',coalesce(j->>'subcategory',''),(j->>'fixed')::boolean,coalesce(j->>'kind',''),coalesce(j->>'linkedId',''))
 from public.finance_transactions t join jsonb_array_elements(p_payload->'transactions') j on t.id=j->>'id' where t.owner_id=u and jsonb_build_array(t.category,t.subcategory,t.fixed,t.kind,t.linked_id) is distinct from jsonb_build_array(j->>'category',coalesce(j->>'subcategory',''),(j->>'fixed')::boolean,coalesce(j->>'kind',''),coalesce(j->>'linkedId',''));
 -- Reject deletion or changes to original bank fields. Classification alone is editable.
 if exists(select 1 from public.finance_transactions t where t.owner_id=u and not exists(select 1 from jsonb_array_elements(p_payload->'transactions') j where j->>'id'=t.id and (j - array['category','subcategory','fixed','reason','kind','linkedId'])=t.raw)) then raise exception 'Originele transacties mogen niet worden verwijderd of gewijzigd'; end if;
 delete from public.finance_categories where owner_id=u;
 insert into public.finance_categories select u,j->>'name',j-'name' from jsonb_array_elements(p_payload->'budgets') j;
 insert into public.finance_transactions(owner_id,id,booking_date,position,amount,category,subcategory,raw,fixed,kind,linked_id)
 select u,j->>'id',(j->>'date')::date,ord,(j->>'amount')::bigint,coalesce(j->>'category',''),coalesce(j->>'subcategory',''),j-array['category','subcategory','fixed','reason','kind','linkedId'],coalesce((j->>'fixed')::boolean,false),coalesce(j->>'kind',''),coalesce(j->>'linkedId','') from jsonb_array_elements(p_payload->'transactions') with ordinality as a(j,ord)
 on conflict(owner_id,id) do update set position=excluded.position,category=excluded.category,subcategory=excluded.subcategory,fixed=excluded.fixed,kind=excluded.kind,linked_id=excluded.linked_id;
 if exists(select 1 from public.finance_transactions t where t.owner_id=u and not (t.kind='' or (t.kind in ('refund','income','regular','extra','saving_in') and t.amount>0) or (t.kind in ('expense','advance','return_contribution','saving_out') and t.amount<0) or t.kind='other')) then raise exception 'Ongeldig transactietype of bedrag'; end if;
 if exists(select 1 from public.finance_transactions t where t.owner_id=u and t.linked_id<>'' and (t.kind<>'refund' or not exists(select 1 from public.finance_transactions x where x.owner_id=u and x.id=t.linked_id and x.kind in ('expense','advance') and x.category=t.category and x.subcategory=t.subcategory and x.fixed=t.fixed and x.booking_date<=t.booking_date))) then raise exception 'Ongeldige terugbetalingskoppeling'; end if;
 if exists(select 1 from public.finance_transactions t join public.finance_transactions x on x.owner_id=t.owner_id and x.id=t.linked_id where t.owner_id=u and t.linked_id<>'' group by x.id,x.amount having sum(t.amount)>-x.amount) then raise exception 'Terugbetaling groter dan oorspronkelijke uitgave'; end if;
 delete from public.finance_rules where owner_id=u;
 insert into public.finance_rules select u,key,value from jsonb_each(p_payload->'rules');
 insert into public.finance_settings(owner_id,accounts) values(u,coalesce(p_payload->'accounts','[]'::jsonb)) on conflict(owner_id) do update set accounts=excluded.accounts;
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
 select jsonb_build_object('budgets',coalesce((select jsonb_agg(settings||jsonb_build_object('name',name) order by name) from public.finance_categories where owner_id=u),'[]'::jsonb),'transactions',coalesce((select jsonb_agg(raw||jsonb_build_object('category',category,'subcategory',subcategory,'fixed',fixed,'kind',kind,'linkedId',linked_id) order by position) from public.finance_transactions where owner_id=u),'[]'::jsonb),'accounts',coalesce((select accounts from public.finance_settings where owner_id=u),'[]'::jsonb),'rules',coalesce((select jsonb_object_agg(rule_key,rule) from public.finance_rules where owner_id=u),'{}'::jsonb)) into p;
 return jsonb_build_object('payload',p,'revision',r);
end $$;
revoke all on function public.finance_read(jsonb),public.finance_write(jsonb,bigint) from public,anon;
grant execute on function public.finance_read(jsonb),public.finance_write(jsonb,bigint) to authenticated;

create or replace function public.finance_reset(p_revision bigint,p_confirmation text,p_clear_budgets boolean) returns bigint language plpgsql security definer set search_path = '' as $$
declare u uuid:=auth.uid(); r bigint; snap jsonb;
begin
 if u is null or p_confirmation is distinct from 'RESET' then raise exception 'Bevestiging vereist'; end if;
 select revision into r from public.household_state where owner_id=u for update;
 if r is null or r<>p_revision then raise exception 'Conflict: herlaad de administratie'; end if;
 if not exists(select 1 from public.finance_migrated where owner_id=u) then raise exception 'Open eerst de administratie'; end if;
 snap:=public.finance_read('{}'::jsonb);
 insert into public.finance_reset_backup(owner_id,revision,snapshot,history) values(u,r,snap,coalesce((select jsonb_agg(to_jsonb(h)) from public.finance_history h where owner_id=u),'[]'::jsonb));
 delete from public.finance_history where owner_id=u;
 delete from public.finance_transactions where owner_id=u;
 delete from public.finance_rules where owner_id=u;
 if p_clear_budgets then update public.finance_categories set settings=settings||'{"amount":0,"configured":false,"overrides":{}}'::jsonb where owner_id=u; end if;
 update public.household_state set revision=r+1,updated_at=now() where owner_id=u;
 return r+1;
end $$;
revoke all on function public.finance_reset(bigint,text,boolean) from public,anon;
grant execute on function public.finance_reset(bigint,text,boolean) to authenticated;
commit;
