-- Storage for contact icons; safe to apply repeatedly.
begin;
alter table public.contacts
  add column if not exists custom_data jsonb not null default '{}'::jsonb;
notify pgrst, 'reload schema';
commit;
