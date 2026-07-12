-- Usuwa tylko stare, zdublowane zdarzenia spotkan Joanny.
-- Nowa historia z 20260712_joanna_history_backfill.sql pozostaje bez zmian.

begin;

delete from public.contact_events event
using public.contacts contact
where event.contact_id = contact.id
  and lower(trim(contact.contact_name)) = 'joanna'
  and lower(trim(contact.address)) = 'wielowieś 68'
  and event.event_type in (
    'meeting_scheduled',
    'meeting_missed',
    'meeting_rescheduled'
  )
  and event.created_at not in (
    timestamptz '2026-07-06 10:00:00+02',
    timestamptz '2026-07-07 10:00:00+02',
    timestamptz '2026-07-07 12:00:00+02',
    timestamptz '2026-07-09 10:00:00+02',
    timestamptz '2026-07-11 18:00:00+02'
  );

commit;
