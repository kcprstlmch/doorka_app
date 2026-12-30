-- Destructive one-off cleanup.
-- Purpose: remove Stanislaw only from W realizacji (`public.clients`)
-- and keep his scheduled meeting/contact in `public.contacts`.
--
-- Run manually in Supabase SQL Editor.
-- Before running DELETE, run the SELECT first and confirm it shows only the
-- realization record that should disappear.

-- 1) Preview the record(s) that would be removed from W realizacji.
select
  c.id,
  c.agent_id,
  u.email as agent_email,
  c.client_name,
  c.phone,
  c.correspondence_address,
  c.installation_address,
  c.product_name,
  c.status,
  c.source_contact_id,
  c.archived_at
from public.clients c
left join auth.users u on u.id = c.agent_id
where u.email = 'kcprstlmch@gmail.com'
  and c.client_name ilike '%stanis%';

-- 2) Delete only from W realizacji.
-- This does not touch public.contacts, so the Umowione spotkanie remains.
delete from public.clients c
using auth.users u
where u.id = c.agent_id
  and u.email = 'kcprstlmch@gmail.com'
  and c.client_name ilike '%stanis%';
