-- DRAFT: not executed. Requires separate approval and a test database first.
-- No legacy records are modified or backfilled by this script.
begin;

create table public.contact_meetings (
  id uuid primary key,
  agent_id uuid not null references auth.users(id),
  contact_id uuid not null references public.contacts(id) on delete restrict,
  scheduled_date date not null,
  scheduled_time time(0),
  topic text not null default '',
  note text not null default '',
  awareness text not null default '',
  result text not null default '' check (
    result in ('', 'signed_contract', 'interested', 'not_interested', 'missed', 'postponed')
  ),
  not_sold_reason text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index contact_meetings_agent_contact_date_idx
  on public.contact_meetings(agent_id, contact_id, scheduled_date, scheduled_time);

alter table public.contact_meetings enable row level security;
revoke all on public.contact_meetings from anon;
grant select, insert, update, delete on public.contact_meetings to authenticated;

create policy "Owner reads meetings for owned contacts"
on public.contact_meetings for select to authenticated
using (
  agent_id = (select auth.uid()) and exists (
    select 1 from public.contacts c
    where c.id = contact_id and c.agent_id = (select auth.uid())
  )
);

create policy "Owner creates meetings for owned contacts"
on public.contact_meetings for insert to authenticated
with check (
  agent_id = (select auth.uid()) and exists (
    select 1 from public.contacts c
    where c.id = contact_id and c.agent_id = (select auth.uid())
  )
);

create policy "Owner edits meetings for owned contacts"
on public.contact_meetings for update to authenticated
using (
  agent_id = (select auth.uid()) and exists (
    select 1 from public.contacts c
    where c.id = contact_id and c.agent_id = (select auth.uid())
  )
)
with check (
  agent_id = (select auth.uid()) and exists (
    select 1 from public.contacts c
    where c.id = contact_id and c.agent_id = (select auth.uid())
  )
);

create policy "Owner deletes meetings for owned contacts"
on public.contact_meetings for delete to authenticated
using (
  agent_id = (select auth.uid()) and exists (
    select 1 from public.contacts c
    where c.id = contact_id and c.agent_id = (select auth.uid())
  )
);

create function public.guard_contact_meeting_identity()
returns trigger language plpgsql set search_path = '' as $$
begin
  if new.id is distinct from old.id
    or new.agent_id is distinct from old.agent_id
    or new.contact_id is distinct from old.contact_id
    or new.created_at is distinct from old.created_at then
    raise exception 'Meeting identity and owner cannot change';
  end if;
  new.updated_at := now();
  return new;
end;
$$;

create trigger contact_meetings_guard_update
before update on public.contact_meetings
for each row execute function public.guard_contact_meeting_identity();

commit;
