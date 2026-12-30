-- Głosówki: prywatne pliki, maksymalnie 5 rekordów na agenta i 10 s nagrania.
begin;

create table if not exists public.dashboard_voice_notes (
  id uuid primary key,
  agent_id uuid not null references auth.users(id) on delete cascade,
  object_path text not null unique,
  created_at timestamptz not null default now(),
  duration_ms integer not null check (duration_ms between 1 and 10000),
  waveform jsonb not null default '[]'::jsonb
    check (jsonb_typeof(waveform) = 'array' and jsonb_array_length(waveform) <= 100),
  ready boolean not null default false,
  check (object_path = agent_id::text || '/' || id::text || '.wav')
);
create index if not exists dashboard_voice_notes_agent_created_idx
  on public.dashboard_voice_notes(agent_id, created_at desc, id desc);

create or replace function public.enforce_dashboard_voice_note_limit()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if tg_op = 'UPDATE' then
    if new.agent_id <> old.agent_id or new.id <> old.id then
      raise exception 'voice_note_owner_immutable' using errcode = '23514';
    end if;
    new.ready := old.ready or new.ready;
    return new;
  end if;
  -- Serialize concurrent insertions for this agent, also across devices.
  perform pg_advisory_xact_lock(hashtextextended(new.agent_id::text, 7711));
  if (select count(*) from public.dashboard_voice_notes
      where agent_id = new.agent_id and id <> new.id) >= 5 then
    raise exception 'voice_note_limit_reached' using errcode = '23514';
  end if;
  return new;
end;
$$;
revoke all on function public.enforce_dashboard_voice_note_limit() from public;
drop trigger if exists dashboard_voice_notes_limit on public.dashboard_voice_notes;
create trigger dashboard_voice_notes_limit
before insert or update on public.dashboard_voice_notes
for each row execute function public.enforce_dashboard_voice_note_limit();

alter table public.dashboard_voice_notes enable row level security;
revoke all on public.dashboard_voice_notes from anon;
grant select, insert, update, delete on public.dashboard_voice_notes to authenticated;
drop policy if exists "Own voice notes" on public.dashboard_voice_notes;
create policy "Own voice notes" on public.dashboard_voice_notes
for all to authenticated
using ((select auth.uid()) = agent_id)
with check ((select auth.uid()) = agent_id);

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('dashboard-voice-notes', 'dashboard-voice-notes', false, 330000, array['audio/wav', 'audio/x-wav'])
on conflict (id) do update set public = false,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "Read own voice recordings" on storage.objects;
create policy "Read own voice recordings" on storage.objects
for select to authenticated
using (bucket_id = 'dashboard-voice-notes'
  and (storage.foldername(name))[1] = (select auth.uid())::text);

drop policy if exists "Upload own voice recordings" on storage.objects;
create policy "Upload own voice recordings" on storage.objects
for insert to authenticated
with check (bucket_id = 'dashboard-voice-notes'
  and (storage.foldername(name))[1] = (select auth.uid())::text
  and exists (select 1 from public.dashboard_voice_notes n
    where n.agent_id = (select auth.uid()) and n.object_path = name));

drop policy if exists "Replace own voice recordings" on storage.objects;
create policy "Replace own voice recordings" on storage.objects
for update to authenticated
using (bucket_id = 'dashboard-voice-notes'
  and (storage.foldername(name))[1] = (select auth.uid())::text)
with check (bucket_id = 'dashboard-voice-notes'
  and (storage.foldername(name))[1] = (select auth.uid())::text
  and exists (select 1 from public.dashboard_voice_notes n
    where n.agent_id = (select auth.uid()) and n.object_path = name));

drop policy if exists "Delete own voice recordings" on storage.objects;
create policy "Delete own voice recordings" on storage.objects
for delete to authenticated
using (bucket_id = 'dashboard-voice-notes'
  and (storage.foldername(name))[1] = (select auth.uid())::text);

commit;
