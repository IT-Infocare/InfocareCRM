-- =====================================================================
-- Align public.leads foreign keys with public.users and public.customers
-- and backfill missing customer_id, company_id, captured_by_user_id,
-- created_by, and owner_id.
-- Type-safe whether customers.id / users.id / leads.* are uuid or text.
-- (additive, idempotent, NOT yet applied — run in Supabase SQL Editor)
-- =====================================================================

do $$
declare
  c record;
  customers_id_type text;
  users_id_type text;
  lead_company_id_type text;
  lead_customer_id_type text;
  lead_created_by_type text;
  lead_owner_id_type text;
  uuid_re constant text := '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$';
begin
  if to_regclass('public.leads') is null then
    return;
  end if;

  select data_type into lead_company_id_type
  from information_schema.columns
  where table_schema = 'public' and table_name = 'leads' and column_name = 'company_id';

  select data_type into lead_customer_id_type
  from information_schema.columns
  where table_schema = 'public' and table_name = 'leads' and column_name = 'customer_id';

  select data_type into lead_created_by_type
  from information_schema.columns
  where table_schema = 'public' and table_name = 'leads' and column_name = 'created_by';

  select data_type into lead_owner_id_type
  from information_schema.columns
  where table_schema = 'public' and table_name = 'leads' and column_name = 'owner_id';

  -- 1. Drop old leads.company_id FK (which pointed to public.companies)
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
    select data_type into customers_id_type
    from information_schema.columns
    where table_schema = 'public' and table_name = 'customers' and column_name = 'id';

    -- Clear orphan company_id values not present in customers
    if lead_company_id_type is not null then
      execute $q$
        update public.leads l
           set company_id = null
         where l.company_id is not null
           and not exists (
             select 1 from public.customers cu where cu.id::text = l.company_id::text
           )
      $q$;
    end if;

    -- Backfill missing customer_id by matching phone or email in customers
    if lead_customer_id_type = 'uuid' then
      execute format($q$
        update public.leads l
           set customer_id = cu.id::text::uuid
          from public.customers cu
         where l.customer_id is null
           and cu.id::text ~* %L
           and (
             (coalesce(trim(l.phone), '') <> '' and trim(l.phone) = trim(coalesce(cu.phone, '')))
             or (coalesce(trim(l.email), '') <> '' and lower(trim(l.email)) = lower(trim(coalesce(cu.email, ''))))
           )
      $q$, uuid_re);
    elsif lead_customer_id_type is not null then
      execute $q$
        update public.leads l
           set customer_id = cu.id::text
          from public.customers cu
         where l.customer_id is null
           and (
             (coalesce(trim(l.phone), '') <> '' and trim(l.phone) = trim(coalesce(cu.phone, '')))
             or (coalesce(trim(l.email), '') <> '' and lower(trim(l.email)) = lower(trim(coalesce(cu.email, ''))))
           )
      $q$;
    end if;

    -- Backfill company_id = customer_id on existing leads
    if lead_company_id_type = 'uuid' and lead_customer_id_type is not null then
      execute format($q$
        update public.leads l
           set company_id = l.customer_id::text::uuid
         where l.company_id is null
           and l.customer_id is not null
           and l.customer_id::text ~* %L
           and exists (select 1 from public.customers cu where cu.id::text = l.customer_id::text)
      $q$, uuid_re);
    elsif lead_company_id_type is not null and lead_customer_id_type is not null then
      execute $q$
        update public.leads l
           set company_id = l.customer_id::text
         where l.company_id is null
           and l.customer_id is not null
           and exists (select 1 from public.customers cu where cu.id::text = l.customer_id::text)
      $q$;
    end if;

    -- Add FK only when leads.company_id and customers.id have the same type
    if lead_company_id_type is not null and lead_company_id_type = customers_id_type then
      alter table public.leads
        add constraint leads_company_id_customer_fkey
        foreign key (company_id) references public.customers (id) on delete set null;
    end if;
  end if;

  -- 2. Drop old leads.created_by and leads.owner_id FKs (which pointed to public.profiles)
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

    -- Clear orphans and add FKs only when column types match public.users.id
    if lead_created_by_type is not null and lead_created_by_type = users_id_type then
      execute $q$
        update public.leads l
           set created_by = null
         where l.created_by is not null
           and not exists (select 1 from public.users u where u.id::text = l.created_by::text)
      $q$;
      alter table public.leads
        add constraint leads_created_by_users_fkey
        foreign key (created_by) references public.users (id) on delete set null;
    end if;

    if lead_owner_id_type is not null and lead_owner_id_type = users_id_type then
      execute $q$
        update public.leads l
           set owner_id = null
         where l.owner_id is not null
           and not exists (select 1 from public.users u where u.id::text = l.owner_id::text)
      $q$;
      alter table public.leads
        add constraint leads_owner_id_users_fkey
        foreign key (owner_id) references public.users (id) on delete set null;
    end if;

    -- 3. Backfill captured_by_user_id, created_by, and owner_id on existing leads
    alter table public.leads add column if not exists captured_by_user_id text;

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

    -- Fill created_by from captured_by_user_id
    if lead_created_by_type = 'uuid' then
      execute format($q$
        update public.leads
           set created_by = captured_by_user_id::uuid
         where created_by is null
           and captured_by_user_id ~* %L
      $q$, uuid_re);
    elsif lead_created_by_type is not null then
      execute $q$
        update public.leads
           set created_by = captured_by_user_id
         where created_by is null
           and captured_by_user_id is not null
      $q$;
    end if;

    -- Fill owner_id from owner_name match, falling back to created_by
    if lead_owner_id_type = 'uuid' then
      execute format($q$
        update public.leads l
           set owner_id = u.id::text::uuid
          from public.users u
         where l.owner_id is null
           and l.owner_name is not null
           and u.id::text ~* %L
           and (
             lower(trim(l.owner_name)) = lower(trim(coalesce(u.name, '')))
             or lower(trim(l.owner_name)) = lower(trim(coalesce(u.username, '')))
             or lower(trim(l.owner_name)) = lower(trim(coalesce(u.email, '')))
           )
      $q$, uuid_re);
      execute format($q$
        update public.leads
           set owner_id = created_by::text::uuid
         where owner_id is null
           and created_by is not null
           and created_by::text ~* %L
      $q$, uuid_re);
    elsif lead_owner_id_type is not null then
      execute $q$
        update public.leads l
           set owner_id = u.id::text
          from public.users u
         where l.owner_id is null
           and l.owner_name is not null
           and (
             lower(trim(l.owner_name)) = lower(trim(coalesce(u.name, '')))
             or lower(trim(l.owner_name)) = lower(trim(coalesce(u.username, '')))
             or lower(trim(l.owner_name)) = lower(trim(coalesce(u.email, '')))
           )
      $q$;
      execute $q$
        update public.leads
           set owner_id = created_by::text
         where owner_id is null
           and created_by is not null
      $q$;
    end if;
  end if;
end $$;

notify pgrst, 'reload schema';
