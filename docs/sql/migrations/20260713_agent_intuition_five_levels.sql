-- Aktualizacja skali intuicji agenta do pięciu poziomów.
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
