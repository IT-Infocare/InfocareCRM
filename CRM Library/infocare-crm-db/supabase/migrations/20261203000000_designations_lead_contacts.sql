-- Designations master + extra lead contact columns + 'BNI Reference' lead source (additive, idempotent, NOT applied)
-- Rollback: drop table public.designations; alter table public.leads drop column designation, contact_name_2,
--   contact_number_2, designation_2 (only with approval). Enum values cannot be removed.

create table if not exists public.designations (
  id          uuid primary key default gen_random_uuid(),
  name        text not null unique,
  is_active   boolean not null default true,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);
create unique index if not exists designations_name_lower_uidx on public.designations (lower(name));

insert into public.designations (name) values
  ('Owner'),('Managing Director'),('CEO'),('General Manager'),('Manager'),
  ('Purchase Manager'),('Procurement Officer'),('Engineer'),('Accountant'),('Director')
on conflict do nothing;

grant select, insert, update, delete on public.designations to authenticated, service_role;

alter table public.designations enable row level security;
drop policy if exists rbac_designations_select on public.designations;
drop policy if exists rbac_designations_insert on public.designations;
drop policy if exists rbac_designations_update on public.designations;
drop policy if exists rbac_designations_delete on public.designations;
create policy rbac_designations_select on public.designations for select to authenticated
  using (public.current_user_role() in ('admin','management','branch_sales','kerala_back_office','viewer'));
create policy rbac_designations_insert on public.designations for insert to authenticated
  with check (public.current_user_role() in ('admin','management','branch_sales','kerala_back_office'));
create policy rbac_designations_update on public.designations for update to authenticated
  using (public.current_user_role() in ('admin','management'))
  with check (public.current_user_role() in ('admin','management'));
create policy rbac_designations_delete on public.designations for delete to authenticated
  using (public.current_user_role() in ('admin','management'));

do $$
declare
  c record;
  conname text;
begin
  if to_regclass('public.leads') is null then return; end if;

  alter table public.leads add column if not exists designation text;
  alter table public.leads add column if not exists contact_name_2 text;
  alter table public.leads add column if not exists contact_number_2 text;
  alter table public.leads add column if not exists designation_2 text;

  -- lead source: enum (core schema) -> add value; check constraint -> note only; text -> nothing
  for c in select column_name, data_type, udt_name from information_schema.columns
           where table_schema='public' and table_name='leads' and column_name in ('source','lead_source') loop
    if c.data_type = 'USER-DEFINED' then
      execute format('alter type public.%I add value if not exists %L', c.udt_name, 'bni_reference');
    end if;
  end loop;
  for conname in select pg_get_constraintdef(oid) from pg_constraint
                 where conrelid='public.leads'::regclass and contype='c'
                   and pg_get_constraintdef(oid) ~* '(lead_)?source' loop
    raise notice 'leads has a source CHECK constraint needing manual review: %', conname;
  end loop;
end $$;

notify pgrst, 'reload schema';
