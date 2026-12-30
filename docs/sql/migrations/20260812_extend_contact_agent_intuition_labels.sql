-- Pozwala zapisywać nowe etykiety kontaktu w istniejącym polu agent_intuition.
-- Migracja nie usuwa żadnych danych.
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
      'will_not_sell',
      'label_decision_maker',
      'label_relationship',
      'label_offer_hunter',
      'label_suspicious',
      'label_specific'
    )
  );
