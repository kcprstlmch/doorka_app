-- Adds durable map location fields for contacts.
-- Safe migration: keeps existing contacts and only adds nullable columns.

alter table public.contacts
  add column if not exists latitude double precision,
  add column if not exists longitude double precision,
  add column if not exists map_address text,
  add column if not exists geocoded_at timestamptz;

create index if not exists contacts_agent_location_idx
on public.contacts(agent_id, latitude, longitude)
where latitude is not null and longitude is not null;
