# Model danych

Ten plik jest glownym zrodlem prawdy dla aktualnego, uproszczonego modelu Supabase.
Model ma wspierac mechanike trzech ukrytych etapow: Kontakt, Umowione, W realizacji.

## Zasady glowne
Supabase jest glownym zrodlem danych.
Kazdy agent widzi tylko swoje dane dzieki RLS.
Stare tabele z webowego CRM nie sa czescia aktualnego modelu aplikacji.

Glowne tabele:
- `profiles`
- `contacts`
- `clients`
- `contact_events`

Historyczne / robocze tabele, ktore moga istniec w bazie, ale nie steruja aktualnym UX:
- `lead_sessions`
- `work_cycles`

## `profiles`
Tabela profilu uzytkownika polaczona z Supabase Auth.
Haslo jest obslugiwane przez Supabase Auth, nie przez `profiles`.

## `contacts`
Tabela wszystkich kontaktow i spotkan agentow.
Kazdy rekord ma przypisanie do agenta, wiec agent widzi tylko swoje dane.

Pola widoczne dla uzytkownika:
- `contact_name`
- `phone`
- `address`
- `note`
- `contact_date`
- `contact_time`
- `meeting_time`

Ukryty etap systemowy:
- `contact` - Kontakt,
- `scheduled_meeting` - Umowione,
- rekord w `clients` - W realizacji.

Ten etap nie jest widoczny dla uzytkownika jako pole statusu.
Sluzy aplikacji do wyboru sekcji, akcji i statystyk.

Inne historyczne wartosci `contacts.status`, takie jak `meeting_done`, `signed_contract`, `interested`, `not_interested`, `no_contact`, `postponed`, moga nadal istniec w danych jako wyniki albo kompatybilnosc, ale nie sa docelowym widocznym statusem kontaktu.

Stare statusy:
- `quick_contact`
- `to_visit`
- `to_call`
- `visit_required`

powinny byc mapowane do `contact`.

## `clients`
Tabela sekcji W realizacji.
Na tym etapie jeden wpis w `clients` oznacza jedna sprawe realizacyjna klienta.
Spisana umowa moze zostac przeniesiona z kontaktu do `clients`.

## `lead_sessions`
Historyczna/robocza tabela sesji dnia umawiania spotkan.
Aktualna aplikacja nie uzywa sesji leadowania ani stopera do organizacji pracy.

Podstawowe pola:
- `agent_id`
- `session_date`
- `scheduled_meetings_count`
- `collected_contacts_count`
- `work_seconds`
- `break_seconds`
- `created_at`

## `work_cycles`
Historyczna/robocza tabela cykli pracy agenta.
Aktualna aplikacja nie uzywa cykli pracy jako mechanizmu organizacji dnia.
Agent organizuje czas pracy przez kalendarz w sekcji Statystyka.

Podstawowe pola:
- `agent_id`
- `lead_date`
- `sales_date`
- `status`
- `scheduled_count`
- `leads_count`
- `completed_meetings_count`
- `postponed_count`
- `missed_count`
- `signed_contracts_count`
- `closed_at`
- `created_at`

## `contact_events`
Tabela historii dzialan kontaktu.
Moze zapisywac:
- dodanie kontaktu,
- zmiane etapu systemowego,
- start spotkania,
- zakonczenie spotkania,
- przelozenie,
- przeniesienie do W realizacji.

## RLS
RLS ma pilnowac, zeby agent widzial tylko swoje rekordy w:
- `contacts`
- `clients`
- `contact_events`

Profil uzytkownika jest widoczny tylko dla wlasciciela profilu.

## Statystyki
Statystyki powinny byc wyliczane z danych w `contacts`, `clients` i `contact_events`.
Umowione spotkania sa liczone po rekordach spotkan z konkretna data, a nie po samym kliknieciu Start.
