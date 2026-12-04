-- Industry master + link from customers and leads

create table if not exists public.industries (
  id          uuid primary key default gen_random_uuid(),
  code        text not null unique,
  name        text not null,
  is_active   boolean not null default true,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

alter table public.customers add column if not exists industry_id uuid
  references public.industries(id) on delete set null;
alter table public.leads add column if not exists industry_id uuid
  references public.industries(id) on delete set null;

create index if not exists customers_industry_idx on public.customers(industry_id);
create index if not exists leads_industry_idx on public.leads(industry_id);

-- Same as the other app tables: the API server uses the publishable key, so RLS must be off.
alter table public.industries disable row level security;

grant all on public.industries to authenticated, service_role, anon;

notify pgrst, 'reload schema';
