-- =====================================================================
-- Align public.leads foreign keys with public.users and public.customers
-- and backfill missing company_id, captured_by_user_id, created_by, owner_id.
-- (additive, idempotent, NOT yet applied — run in Supabase SQL Editor)
-- =====================================================================

do $$
declare
  c record;
  users_id_type text;
begin
  if to_regclass('public.leads') is null then
    return;
  end if;

  -- 1. Re-point leads.company_id FK from public.companies(id) -> public.customers(id)
  for c in
    select conname
    from pg_constraint
    where conrelid = 'public.leads'::regclass
      and contype = 'f'
      and pg_get_constraintdef(oid) ~* 'foreign key \(company_id\)'
  loop
    execute format('alter table public.leads drop constraint if exists %I', c.conname);
  end loop;

  if to_regclass('public.customers') is not null then
    -- Clear any orphan company_id values that do not exist in customers before adding FK
    update public.leads l
       set company_id = null
     where l.company_id is not null
       and not exists (select 1 from public.customers cu where cu.id = l.company_id);

    -- Backfill missing customer_id from matching customers (phone/email), then sync company_id = customer_id
    if exists (
      select 1 from information_schema.columns
      where table_schema = 'public' and table_name = 'leads' and column_name = 'customer_id'
    ) then
      update public.leads l
         set customer_id = cu.id
        from public.customers cu
       where l.customer_id is null
         and (
           (coalesce(trim(l.phone), '') <> '' and trim(l.phone) = trim(cu.phone))
           or (coalesce(trim(l.email), '') <> '' and lower(trim(l.email)) = lower(trim(cu.email)))
         );

      update public.leads l
         set company_id = l.customer_id
       where l.company_id is null
         and l.customer_id is not null
         and exists (select 1 from public.customers cu where cu.id = l.customer_id);
    end if;

    alter table public.leads
      add constraint leads_company_id_customer_fkey
      foreign key (company_id) references public.customers (id) on delete set null;
  end if;

  -- 2. Re-point leads.created_by and leads.owner_id FKs from public.profiles(id) -> public.users(id)
  for c in
    select conname
    from pg_constraint
    where conrelid = 'public.leads'::regclass
      and contype = 'f'
      and (
        pg_get_constraintdef(oid) ~* 'foreign key \(created_by\)'
        or pg_get_constraintdef(oid) ~* 'foreign key \(owner_id\)'
      )
  loop
    execute format('alter table public.leads drop constraint if exists %I', c.conname);
  end loop;

  if to_regclass('public.users') is not null then
    select data_type into users_id_type
    from information_schema.columns
    where table_schema = 'public' and table_name = 'users' and column_name = 'id';

    if users_id_type = 'uuid' then
      -- Clear any orphan created_by / owner_id not present in public.users before adding FK
      update public.leads l
         set created_by = null
       where l.created_by is not null
         and not exists (select 1 from public.users u where u.id = l.created_by);

      update public.leads l
         set owner_id = null
       where l.owner_id is not null
         and not exists (select 1 from public.users u where u.id = l.owner_id);

      alter table public.leads
        add constraint leads_created_by_users_fkey
        foreign key (created_by) references public.users (id) on delete set null;

      alter table public.leads
        add constraint leads_owner_id_users_fkey
        foreign key (owner_id) references public.users (id) on delete set null;
    end if;

    -- 3. Backfill captured_by_user_id, created_by, and owner_id on existing leads
    alter table public.leads add column if not exists captured_by_user_id text;

    -- Match captured_by or owner_name against users (name / username / email)
    execute $q$
      update public.leads l
         set captured_by_user_id = u.id::text
        from public.users u
       where l.captured_by_user_id is null
         and (
           (l.captured_by is not null and (
             lower(trim(l.captured_by)) = lower(trim(coalesce(u.name, '')))
             or lower(trim(l.captured_by)) = lower(trim(coalesce(u.username, '')))
             or lower(trim(l.captured_by)) = lower(trim(coalesce(u.email, '')))
           ))
           or (l.owner_name is not null and (
             lower(trim(l.owner_name)) = lower(trim(coalesce(u.name, '')))
             or lower(trim(l.owner_name)) = lower(trim(coalesce(u.username, '')))
             or lower(trim(l.owner_name)) = lower(trim(coalesce(u.email, '')))
           ))
         )
    $q$;

    -- Fill created_by from captured_by_user_id where it is a valid UUID
    update public.leads
       set created_by = captured_by_user_id::uuid
     where created_by is null
       and captured_by_user_id ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$';

    -- Fill owner_id from owner_name match, falling back to created_by
    execute $q$
      update public.leads l
         set owner_id = u.id::uuid
        from public.users u
       where l.owner_id is null
         and l.owner_name is not null
         and u.id::text ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
         and (
           lower(trim(l.owner_name)) = lower(trim(coalesce(u.name, '')))
           or lower(trim(l.owner_name)) = lower(trim(coalesce(u.username, '')))
           or lower(trim(l.owner_name)) = lower(trim(coalesce(u.email, '')))
         )
    $q$;

    update public.leads
       set owner_id = created_by
     where owner_id is null
       and created_by is not null;
  end if;
end $$;

notify pgrst, 'reload schema';
