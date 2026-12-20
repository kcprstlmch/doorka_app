-- Preserve signed-contract totals and historical client data before removing
-- the separate realizations table. Run in the Supabase SQL editor.
begin;

insert into public.contact_events (
  agent_id,
  contact_id,
  event_type,
  event_note,
  metadata,
  created_at
)
select
  c.agent_id,
  c.source_contact_id,
  'contract_signed',
  'Spisana umowa (zapis przeniesiony z dawnej sekcji realizacji).',
  jsonb_build_object(
    'legacy_client_id', c.id::text,
    'contact_name', coalesce(nullif(c.client_name, ''), source.contact_name, ''),
    'phone', coalesce(c.phone, ''),
    'address', coalesce(nullif(c.installation_address, ''), c.correspondence_address, source.address, ''),
    'product_name', coalesce(c.product_name, ''),
    'contact_date', source.contact_date,
    'contact_time', source.contact_time,
    'contract_signed_at', c.contract_signed_at,
    'legacy_status', c.status,
    'count_in_stats', true
  ),
  coalesce(c.contract_signed_at::timestamptz, c.last_activity_at, now())
from public.clients c
left join public.contacts source on source.id = c.source_contact_id
where not exists (
  select 1
  from public.contact_events e
  where e.event_type = 'contract_signed'
    and e.metadata ->> 'legacy_client_id' = c.id::text
);

update public.contacts c
set status = 'signed_contract',
    meeting_result = 'signed_contract',
    contact_notification = null
where exists (
  select 1
  from public.clients legacy
  where legacy.source_contact_id = c.id
) or c.moved_to_client_at is not null;

delete from public.contact_events
where event_type = 'realization_stage_changed';

drop table public.clients;
alter table public.contacts drop column if exists moved_to_client_at;

commit;
