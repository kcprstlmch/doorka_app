-- Keeps anonymous statistics when a contact is permanently removed.
-- Run manually in Supabase SQL Editor before using permanent contact deletion.

begin;

create table if not exists public.contact_statistics_events (
  id uuid primary key,
  agent_id uuid not null references auth.users(id) on delete cascade,
  contact_id uuid not null,
  event_type text not null,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null
);

create index if not exists contact_statistics_events_agent_created_idx
  on public.contact_statistics_events(agent_id, created_at desc);

alter table public.contact_statistics_events enable row level security;

drop policy if exists "Contact statistics events are readable by owner"
  on public.contact_statistics_events;
create policy "Contact statistics events are readable by owner"
on public.contact_statistics_events for select to authenticated
using (auth.uid() = agent_id);

drop policy if exists "Contact statistics events are insertable by owner"
  on public.contact_statistics_events;
create policy "Contact statistics events are insertable by owner"
on public.contact_statistics_events for insert to authenticated
with check (auth.uid() = agent_id);

drop policy if exists "Contact statistics events are deletable by owner"
  on public.contact_statistics_events;
create policy "Contact statistics events are deletable by owner"
on public.contact_statistics_events for delete to authenticated
using (auth.uid() = agent_id);

comment on table public.contact_statistics_events is
  'Anonymized, stats-only events retained after a contact is permanently deleted.';

commit;
