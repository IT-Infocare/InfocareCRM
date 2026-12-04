alter table public.customers add column if not exists contact_name_2 text;
notify pgrst, 'reload schema';
