-- Removes the explicit test contact confirmed by the user.
-- Scoped by id plus name/address to avoid touching any real contact.

delete from public.contacts
where id = '6241225e-cf98-4bb9-826c-f130e235f358'
  and contact_name = 'Przykład'
  and address = 'Jakiś tam';
