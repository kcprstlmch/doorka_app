-- Osobiste oznaczenie agenta dla kontaktu.
-- Domyslna wartosc pozostaje pusta i jest pokazywana jako Nie wiem.
alter table public.contacts
  add column if not exists agent_intuition text;

alter table public.contacts
  drop constraint if exists contacts_agent_intuition_check;

alter table public.contacts
  add constraint contacts_agent_intuition_check
  check (
    agent_intuition is null
    or agent_intuition in (
      'will_sell',
      'likely_will_sell',
      'unknown',
      'likely_will_not_sell',
      'will_not_sell'
    )
  );
