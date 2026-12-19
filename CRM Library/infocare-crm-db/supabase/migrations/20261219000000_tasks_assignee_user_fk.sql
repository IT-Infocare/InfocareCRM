-- Allow public.tasks.assignee_id to store public.users IDs (or NULL)
-- instead of failing on the legacy foreign key to public.profiles.
-- Safe to run multiple times.

do $$
begin
  if exists (
    select 1
    from pg_constraint
    where conname = 'tasks_assignee_id_fkey'
      and conrelid = 'public.tasks'::regclass
  ) then
    alter table public.tasks drop constraint tasks_assignee_id_fkey;
  end if;
end $$;

alter table public.tasks
  alter column assignee_id drop not null;
