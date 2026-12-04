-- Users: multi-branch assignment
alter table public.users add column if not exists branches text[];
update public.users set branches = string_to_array(replace(branch, ', ', ','), ',') where branches is null and branch is not null;

-- Customer master: extra contact fields
alter table public.customers add column if not exists designation      text;
alter table public.customers add column if not exists contact_number_2 text;
alter table public.customers add column if not exists designation_2    text;
alter table public.customers add column if not exists mobile_number_2  text;
alter table public.customers add column if not exists remarks          text;

-- Make PostgREST pick up the new columns immediately
notify pgrst, 'reload schema';
