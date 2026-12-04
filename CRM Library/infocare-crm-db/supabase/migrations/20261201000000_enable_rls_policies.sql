-- =====================================================================
-- Enable RLS + role-based policies (additive, idempotent, NOT yet applied)
-- Roles: admin, management, branch_sales, kerala_back_office, viewer
-- Works against either schema variant found in this repo:
--   * core migration : profiles(id uuid, role app_role, branch_id), quotation_lines
--   * legacy/live app: users(id text, role text, branch text), quotation_items
-- Every table/column is checked with to_regclass / information_schema first.
-- service_role bypasses RLS; policies below are for authenticated only.
-- Existing core_schema policies (my_role()-based) are left untouched and
-- are OR-combined with these (permissive) - they never grant more than here
-- except that legacy 'sales'/'back_office' enum values map to the new names.
-- Rollback: drop policies named rbac_* and the rbac helper functions;
--   ALTER TABLE ... DISABLE ROW LEVEL SECURITY only with explicit approval.
-- =====================================================================

-- 1. Creator-id column on leads (nullable; text so it fits uuid or text ids)
do $$
begin
  if to_regclass('public.leads') is not null then
    alter table public.leads add column if not exists captured_by_user_id text;
    create index if not exists leads_captured_by_user_id_idx on public.leads (captured_by_user_id);

    -- best-effort backfill: only unambiguous (single) name matches
    if to_regclass('public.users') is not null then
      execute $q$
        update public.leads l set captured_by_user_id = u.id::text
        from (select lower(trim(name)) n, min(id::text) id from public.users
              group by 1 having count(*) = 1) u
        where l.captured_by_user_id is null and l.captured_by is not null
          and lower(trim(l.captured_by)) = u.n $q$;
    end if;
    if to_regclass('public.profiles') is not null then
      execute $q$
        update public.leads l set captured_by_user_id = p.id::text
        from (select lower(trim(full_name)) n, min(id::text) id from public.profiles
              group by 1 having count(*) = 1) p
        where l.captured_by_user_id is null and l.captured_by is not null
          and lower(trim(l.captured_by)) = p.n $q$;
    end if;
  end if;
end $$;

-- 2. Helpers (SECURITY DEFINER so they can read profiles/users under RLS)
create or replace function public.current_user_role()
returns text language plpgsql stable security definer set search_path = public as $$
declare r text;
begin
  if to_regclass('public.profiles') is not null then
    execute 'select role::text from public.profiles where id = auth.uid() and coalesce(active, true)' into r;
  end if;
  if r is null and to_regclass('public.users') is not null then
    execute 'select role::text from public.users
             where id::text = auth.uid()::text
                or lower(email) = lower(coalesce(auth.jwt() ->> ''email'', ''''))
             limit 1' into r;
  end if;
  r := lower(replace(trim(coalesce(r, '')), ' ', '_'));
  return case r
    when 'admin' then 'admin'
    when 'management' then 'management'
    when 'sales' then 'branch_sales'
    when 'branch_sales' then 'branch_sales'
    when 'back_office' then 'kerala_back_office'
    when 'kerala_back_office' then 'kerala_back_office'
    when 'viewer' then 'viewer'
    else null end;
end $$;

-- lowercase keys (id / code / name) of the caller's branch(es)
create or replace function public.current_user_branch_keys()
returns text[] language plpgsql stable security definer set search_path = public as $$
declare k text[] := '{}'; t text[];
begin
  if to_regclass('public.profiles') is not null then
    execute $q$select array_remove(array[lower(b.id::text), lower(b.code), lower(b.name)], null)
      from public.profiles p join public.branches b on b.id = p.branch_id
      where p.id = auth.uid()$q$ into t;
    k := k || coalesce(t, '{}');
  end if;
  if to_regclass('public.users') is not null then
    execute $q$select array[lower(trim(branch))] ||
        coalesce((select array_agg(lower(trim(x))) from unnest(branches) x), '{}')
      from public.users
      where id::text = auth.uid()::text
         or lower(email) = lower(coalesce(auth.jwt() ->> 'email', ''))
      limit 1$q$ into t;
    k := k || coalesce(t, '{}');
  end if;
  return k;
end $$;

create or replace function public.rbac_in_my_branch(row_branch text)
returns boolean language sql stable security definer set search_path = public as $$
  select row_branch is not null and lower(trim(row_branch)) = any (public.current_user_branch_keys())
$$;

create or replace function public.current_user_id_text()
returns text language sql stable as $$ select auth.uid()::text $$;

grant execute on function public.current_user_role(), public.current_user_branch_keys(),
  public.rbac_in_my_branch(text), public.current_user_id_text() to authenticated;

-- 3. Policies
do $$
declare
  t text; cols text; bexpr text; rd text; wr text; pol text;
  has_branch_id boolean; has_branch boolean;
begin
  -- 3a. branch-scoped tables ------------------------------------------------
  foreach t in array array['leads','customers','contacts','deals','activities','tasks','quotations'] loop
    continue when to_regclass('public.'||t) is null;
    execute format('alter table public.%I enable row level security', t);
    select exists(select 1 from information_schema.columns where table_schema='public' and table_name=t and column_name='branch_id'),
           exists(select 1 from information_schema.columns where table_schema='public' and table_name=t and column_name='branch')
      into has_branch_id, has_branch;
    bexpr := case when has_branch_id then 'public.rbac_in_my_branch(branch_id::text)'
                  when has_branch then 'public.rbac_in_my_branch(branch::text)'
                  else 'false' end;
    -- read: admin/mgmt/KBO/viewer all branches; branch_sales own branch
    rd := format($f$ public.current_user_role() in ('admin','management','kerala_back_office','viewer')
          or (public.current_user_role() = 'branch_sales' and %s) $f$, bexpr);
    -- write: admin/mgmt all; branch_sales own branch; KBO on ops tables only
    wr := format($f$ public.current_user_role() in ('admin','management')
          or (public.current_user_role() = 'branch_sales' and %s) $f$, bexpr);
    if t in ('quotations','tasks','activities') then
      wr := wr || $f$ or public.current_user_role() = 'kerala_back_office' $f$;
    end if;
    execute format('drop policy if exists %I on public.%I', 'rbac_'||t||'_select', t);
    execute format('drop policy if exists %I on public.%I', 'rbac_'||t||'_insert', t);
    execute format('drop policy if exists %I on public.%I', 'rbac_'||t||'_update', t);
    execute format('drop policy if exists %I on public.%I', 'rbac_'||t||'_delete', t);
    execute format('create policy %I on public.%I for select to authenticated using (%s)', 'rbac_'||t||'_select', t, rd);
    execute format('create policy %I on public.%I for insert to authenticated with check (%s)', 'rbac_'||t||'_insert', t, wr);
    execute format('create policy %I on public.%I for update to authenticated using (%s) with check (%s)', 'rbac_'||t||'_update', t, wr, wr);
    execute format('create policy %I on public.%I for delete to authenticated using (public.current_user_role() in (''admin'',''management''))', 'rbac_'||t||'_delete', t);
  end loop;

  -- 3b. quotation line tables follow parent quotation ----------------------
  foreach t in array array['quotation_lines','quotation_items'] loop
    continue when to_regclass('public.'||t) is null or to_regclass('public.quotations') is null;
    execute format('alter table public.%I enable row level security', t);
    execute format('drop policy if exists %I on public.%I', 'rbac_'||t||'_select', t);
    execute format('drop policy if exists %I on public.%I', 'rbac_'||t||'_write', t);
    execute format('create policy %I on public.%I for select to authenticated using (
        exists (select 1 from public.quotations q where q.id::text = %I.quotation_id::text))',
        'rbac_'||t||'_select', t, t);   -- visibility inherited from quotations RLS
    execute format('create policy %I on public.%I for all to authenticated
        using (exists (select 1 from public.quotations q where q.id::text = %I.quotation_id::text)
               and public.current_user_role() in (''admin'',''management'',''branch_sales'',''kerala_back_office''))
        with check (exists (select 1 from public.quotations q where q.id::text = %I.quotation_id::text)
               and public.current_user_role() in (''admin'',''management'',''branch_sales'',''kerala_back_office''))',
        'rbac_'||t||'_write', t, t, t);
  end loop;

  -- 3c. reference tables: any known role reads; admin/management write -----
  foreach t in array array['branches','companies','industries','campaigns','app_settings',
                           'product_bundles','product_bundle_items','profiles','users'] loop
    continue when to_regclass('public.'||t) is null;
    execute format('alter table public.%I enable row level security', t);
    execute format('drop policy if exists %I on public.%I', 'rbac_'||t||'_select', t);
    execute format('drop policy if exists %I on public.%I', 'rbac_'||t||'_write', t);
    execute format('create policy %I on public.%I for select to authenticated using (public.current_user_role() is not null)', 'rbac_'||t||'_select', t);
    execute format('create policy %I on public.%I for all to authenticated
        using (public.current_user_role() = %L) with check (public.current_user_role() = %L)',
        'rbac_'||t||'_write', t, 'admin', 'admin');
  end loop;
  -- management may also maintain non-identity reference data
  foreach t in array array['branches','companies','industries','campaigns','product_bundles','product_bundle_items'] loop
    continue when to_regclass('public.'||t) is null;
    execute format('drop policy if exists %I on public.%I', 'rbac_'||t||'_mgmt_write', t);
    execute format('create policy %I on public.%I for all to authenticated
        using (public.current_user_role() = ''management'') with check (public.current_user_role() = ''management'')',
        'rbac_'||t||'_mgmt_write', t);
  end loop;

  -- 3d. products: all roles read; admin/management/KBO write ---------------
  if to_regclass('public.products') is not null then
    alter table public.products enable row level security;
    drop policy if exists rbac_products_select on public.products;
    drop policy if exists rbac_products_write on public.products;
    create policy rbac_products_select on public.products for select to authenticated
      using (public.current_user_role() is not null);
    create policy rbac_products_write on public.products for all to authenticated
      using (public.current_user_role() in ('admin','management','kerala_back_office'))
      with check (public.current_user_role() in ('admin','management','kerala_back_office'));
  end if;

  -- 3e. product cost table: restricted -------------------------------------
  if to_regclass('public.product_costs') is not null then
    alter table public.product_costs enable row level security;
    drop policy if exists rbac_product_costs_all on public.product_costs;
    create policy rbac_product_costs_all on public.product_costs for all to authenticated
      using (public.current_user_role() in ('admin','management','kerala_back_office'))
      with check (public.current_user_role() in ('admin','management','kerala_back_office'));
  end if;

  -- 3f. logs: admin/management read only (writes via service_role) ---------
  foreach t in array array['ai_logs','audit_log'] loop
    continue when to_regclass('public.'||t) is null;
    execute format('alter table public.%I enable row level security', t);
    execute format('drop policy if exists %I on public.%I', 'rbac_'||t||'_select', t);
    execute format('create policy %I on public.%I for select to authenticated using (public.current_user_role() in (''admin'',''management''))', 'rbac_'||t||'_select', t);
  end loop;
end $$;

-- 4. Cost-free product view for sales/viewer clients (products.cost_price
-- cannot be hidden by RLS; API/frontend should select from this view and a
-- later approved migration can revoke column access on the base table).
do $$
begin
  if exists (select 1 from information_schema.columns where table_schema='public' and table_name='products' and column_name='cost_price') then
    execute 'create or replace view public.products_public with (security_invoker = true) as
      select id, name, sku, category, unit_price, created_at from public.products';
    execute 'grant select on public.products_public to authenticated';
  end if;
end $$;
