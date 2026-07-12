-- Uzupelnienie historycznej sciezki kontaktu Joanny z Wieloscia 68.
-- Nie zmienia contacts ani statystyk. Dopisuje tylko contact_events.
-- Uruchomic jednorazowo w Supabase SQL Editor.

begin;

with target as (
  select id, agent_id
  from public.contacts
  where lower(trim(contact_name)) = 'joanna'
    and lower(trim(address)) = 'wielowieś 68'
  order by created_at desc
  limit 1
), history as (
  select
    target.id as contact_id,
    target.agent_id,
    item.event_type,
    item.event_note,
    item.metadata::jsonb as metadata,
    item.created_at::timestamptz as created_at
  from target
  cross join lateral (values
    ('meeting_scheduled', 'Umówione spotkanie.', jsonb_build_object(
      'contact_date', '2026-07-07', 'contact_time', '10:00'
    ), '2026-07-06 10:00:00+02'),
    ('meeting_missed', 'Spotkanie nieodbyte.', jsonb_build_object(
      'reason', 'Nie było klientki w domu, nie odebrała telefonu.'
    ), '2026-07-07 10:00:00+02'),
    ('meeting_rescheduled', 'Ponownie umówione spotkanie.', jsonb_build_object(
      'contact_date', '2026-07-09', 'contact_time', '10:00'
    ), '2026-07-07 12:00:00+02'),
    ('meeting_missed', 'Spotkanie nieodbyte.', jsonb_build_object(
      'reason', 'Termin nie został ostatecznie potwierdzony.'
    ), '2026-07-09 10:00:00+02'),
    ('meeting_rescheduled', 'Ponownie umówione spotkanie.', jsonb_build_object(
      'contact_date', '2026-07-14', 'contact_time', '10:00',
      'note', 'Klientka nadal zainteresowana.'
    ), '2026-07-11 18:00:00+02')
  ) as item(event_type, event_note, metadata, created_at)
)
insert into public.contact_events (
  agent_id, contact_id, event_type, event_note, metadata, created_at
)
select h.agent_id, h.contact_id, h.event_type, h.event_note, h.metadata, h.created_at
from history h
where not exists (
  select 1
  from public.contact_events existing
  where existing.contact_id = h.contact_id
    and existing.event_type = h.event_type
    and existing.created_at = h.created_at
);

commit;
