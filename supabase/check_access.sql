-- Read-only inspection; execute as project administrator. Not a substitute for cross-account API tests.
select tablename, rowsecurity from pg_tables where schemaname='public' and (tablename like 'finance_%' or tablename='household_state') order by tablename;
select tablename, policyname, roles, cmd, qual, with_check from pg_policies where schemaname='public' and (tablename like 'finance_%' or tablename='household_state') order by tablename, policyname;
select routine_name, grantee, privilege_type from information_schema.routine_privileges where routine_schema='public' and routine_name in ('finance_read','finance_write') order by routine_name,grantee;
select table_name,grantee,privilege_type from information_schema.role_table_grants where table_schema='public' and (table_name like 'finance_%' or table_name='household_state') and grantee in ('anon','authenticated','PUBLIC') order by table_name,grantee,privilege_type;
