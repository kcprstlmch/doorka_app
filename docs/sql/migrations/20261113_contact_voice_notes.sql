begin;

alter table public.dashboard_voice_notes
  add column if not exists contact_id uuid references public.contacts(id) on delete cascade;

alter table public.dashboard_voice_notes
  add constraint contact_voice_note_three_seconds
    check (contact_id is null or duration_ms <= 3000);

create index if not exists voice_notes_contact_idx
  on public.dashboard_voice_notes(agent_id, contact_id, created_at desc);

create or replace function public.enforce_dashboard_voice_note_limit()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if tg_op = 'UPDATE' then
    if new.agent_id <> old.agent_id or new.id <> old.id
        or new.contact_id is distinct from old.contact_id then
      raise exception 'voice_note_owner_immutable' using errcode = '23514';
    end if;
    new.ready := old.ready or new.ready;
    return new;
  end if;
  if new.contact_id is not null and not exists (
    select 1 from public.contacts c
    where c.id = new.contact_id and c.agent_id = new.agent_id
  ) then
    raise exception 'voice_note_contact_not_owned' using errcode = '23514';
  end if;
  perform pg_advisory_xact_lock(hashtextextended(new.agent_id::text, 7711));
  if (select count(*) from public.dashboard_voice_notes n
      where n.agent_id = new.agent_id and n.id <> new.id
        and n.contact_id is not distinct from new.contact_id)
      >= case when new.contact_id is null then 5 else 1 end then
    raise exception 'voice_note_limit_reached' using errcode = '23514';
  end if;
  return new;
end;
$$;

commit;
