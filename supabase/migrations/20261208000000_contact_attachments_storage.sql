insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'contact-attachments',
  'contact-attachments',
  false,
  2097152,
  array['image/jpeg', 'image/png', 'application/pdf']
)
on conflict (id) do update
set
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "Agents can read own contact attachments" on storage.objects;
create policy "Agents can read own contact attachments"
on storage.objects
for select
to authenticated
using (
  bucket_id = 'contact-attachments'
  and (storage.foldername(name))[1] = auth.uid()::text
);

drop policy if exists "Agents can upload own contact attachments" on storage.objects;
create policy "Agents can upload own contact attachments"
on storage.objects
for insert
to authenticated
with check (
  bucket_id = 'contact-attachments'
  and (storage.foldername(name))[1] = auth.uid()::text
);

drop policy if exists "Agents can delete own contact attachments" on storage.objects;
create policy "Agents can delete own contact attachments"
on storage.objects
for delete
to authenticated
using (
  bucket_id = 'contact-attachments'
  and (storage.foldername(name))[1] = auth.uid()::text
);
