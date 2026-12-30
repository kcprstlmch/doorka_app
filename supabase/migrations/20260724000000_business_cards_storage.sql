insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('business-cards', 'business-cards', false, 2097152, array['image/png'])
on conflict (id) do update
set
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "Agents can read own business cards" on storage.objects;
create policy "Agents can read own business cards"
on storage.objects
for select
to authenticated
using (
  bucket_id = 'business-cards'
  and (storage.foldername(name))[1] = auth.uid()::text
);

drop policy if exists "Agents can upload own business cards" on storage.objects;
create policy "Agents can upload own business cards"
on storage.objects
for insert
to authenticated
with check (
  bucket_id = 'business-cards'
  and (storage.foldername(name))[1] = auth.uid()::text
);

drop policy if exists "Agents can update own business cards" on storage.objects;
create policy "Agents can update own business cards"
on storage.objects
for update
to authenticated
using (
  bucket_id = 'business-cards'
  and (storage.foldername(name))[1] = auth.uid()::text
)
with check (
  bucket_id = 'business-cards'
  and (storage.foldername(name))[1] = auth.uid()::text
);
