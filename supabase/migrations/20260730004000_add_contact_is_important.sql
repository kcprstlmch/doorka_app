-- Adds an independent important flag for contacts.
alter table public.contacts
  add column if not exists is_important boolean not null default false;

create index if not exists contacts_is_important_idx
  on public.contacts(is_important);
