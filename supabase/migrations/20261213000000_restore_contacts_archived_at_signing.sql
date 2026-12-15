-- Restore contacts whose current archive timestamp comes from contract signing.
update public.contacts as c
set archived_at = null
where c.status = 'signed_contract'
  and c.archived_at is not null
  and exists (
    select 1
    from public.contact_events as e
    where e.contact_id = c.id
      and e.agent_id = c.agent_id
      and e.event_type = 'contract_signed'
      and (e.metadata ->> 'archived_at')::timestamptz = c.archived_at
  );
