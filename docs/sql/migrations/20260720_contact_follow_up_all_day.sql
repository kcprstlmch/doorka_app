-- Stores whether a planned phone call or visit occupies the whole day.
alter table public.contacts
  add column if not exists contact_follow_up_all_day boolean not null default false;
