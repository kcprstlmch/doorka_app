-- Rodzaj zaplanowanego dzialania kontaktu.
-- Dozwolone wartosci: phone albo visit.
alter table public.contacts
  add column if not exists contact_follow_up_type text;

alter table public.contacts
  drop constraint if exists contacts_follow_up_type_check;

alter table public.contacts
  add constraint contacts_follow_up_type_check
  check (contact_follow_up_type is null or contact_follow_up_type in ('phone', 'visit'));

create index if not exists contacts_follow_up_type_date_idx
on public.contacts(contact_follow_up_type, contact_notification);
