create table if not exists public.field_notes (
  id uuid primary key default gen_random_uuid(),
  agent_id uuid not null references auth.users(id) on delete cascade,
  note text not null,
  latitude double precision not null,
  longitude double precision not null,
  address text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.field_notes enable row level security;

drop policy if exists "Agents can read their field notes" on public.field_notes;
create policy "Agents can read their field notes"
on public.field_notes for select
using (auth.uid() = agent_id);

drop policy if exists "Agents can insert their field notes" on public.field_notes;
create policy "Agents can insert their field notes"
on public.field_notes for insert
with check (auth.uid() = agent_id);

drop policy if exists "Agents can update their field notes" on public.field_notes;
create policy "Agents can update their field notes"
on public.field_notes for update
using (auth.uid() = agent_id)
with check (auth.uid() = agent_id);

drop policy if exists "Agents can delete their field notes" on public.field_notes;
create policy "Agents can delete their field notes"
on public.field_notes for delete
using (auth.uid() = agent_id);
