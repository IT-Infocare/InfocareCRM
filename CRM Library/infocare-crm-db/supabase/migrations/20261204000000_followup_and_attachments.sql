-- =====================================================================
-- Lead follow-up scheduling + generic attachments (additive, idempotent,
-- NOT yet applied). Depends on 20261201000000_enable_rls_policies.sql
-- (public.current_user_role()).
-- Rollback (manual, needs approval):
--   drop table public.attachments;  delete from storage.buckets where id='attachments' (after emptying);
--   alter table public.leads drop column next_follow_up_at, drop column next_follow_up_type;
-- =====================================================================

-- (a) Lead follow-up ------------------------------------------------
alter table public.leads add column if not exists next_follow_up_at timestamptz;
alter table public.leads add column if not exists next_follow_up_type text;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'leads_next_follow_up_type_check') then
    alter table public.leads add constraint leads_next_follow_up_type_check
      check (next_follow_up_type is null or next_follow_up_type in ('visit','call')) not valid;
    alter table public.leads validate constraint leads_next_follow_up_type_check;
  end if;
end $$;

create index if not exists leads_next_follow_up_at_idx
  on public.leads (next_follow_up_at) where next_follow_up_at is not null;

-- (b) Attachments (no existing files table; activities.attachments is jsonb only)
create table if not exists public.attachments (
  id            uuid primary key default gen_random_uuid(),
  entity_type   text not null check (entity_type in ('quotation','lead')),
  entity_id     uuid not null,
  file_name     text not null,
  file_type     text,
  file_size     bigint check (file_size is null or file_size >= 0),
  storage_path  text not null unique,
  uploaded_by   uuid references public.profiles (id) default auth.uid(),
  created_at    timestamptz not null default now()
);
create index if not exists attachments_entity_idx on public.attachments (entity_type, entity_id);
create index if not exists attachments_uploaded_by_idx on public.attachments (uploaded_by);

alter table public.attachments enable row level security;

-- Polymorphic parent: visibility/write inherit from the parent row's own RLS
-- (leads / quotations policies are evaluated for the caller inside EXISTS).
drop policy if exists rbac_attachments_select on public.attachments;
drop policy if exists rbac_attachments_insert on public.attachments;
drop policy if exists rbac_attachments_update on public.attachments;
drop policy if exists rbac_attachments_delete on public.attachments;

create policy rbac_attachments_select on public.attachments for select to authenticated
  using (public.current_user_role() in ('admin','management','branch_sales','kerala_back_office','viewer')
    and ((entity_type = 'lead'      and exists (select 1 from public.leads l      where l.id = attachments.entity_id))
      or (entity_type = 'quotation' and exists (select 1 from public.quotations q where q.id = attachments.entity_id))));

create policy rbac_attachments_insert on public.attachments for insert to authenticated
  with check (public.current_user_role() in ('admin','management','branch_sales','kerala_back_office')
    and ((entity_type = 'lead'      and exists (select 1 from public.leads l      where l.id = attachments.entity_id))
      or (entity_type = 'quotation' and exists (select 1 from public.quotations q where q.id = attachments.entity_id))));

create policy rbac_attachments_update on public.attachments for update to authenticated
  using (public.current_user_role() in ('admin','management'))
  with check (public.current_user_role() in ('admin','management'));

create policy rbac_attachments_delete on public.attachments for delete to authenticated
  using (public.current_user_role() in ('admin','management'));

-- Private bucket. Path convention (backend must follow):
--   attachments/<entity_type>/<entity_id>/<uuid>-<sanitized file_name>
-- No storage.objects policies are added for authenticated: access is only via
-- backend (service_role) presigned URLs, which must authorize per-entity first.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('attachments', 'attachments', false, 26214400,
  array['application/pdf','image/jpeg','image/png','image/webp','image/heic',
        'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
        'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        'application/msword','application/vnd.ms-excel','text/plain'])
on conflict (id) do nothing;
