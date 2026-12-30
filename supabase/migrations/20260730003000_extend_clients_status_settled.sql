-- Allows the realization stage "Rozliczony" without changing existing rows.
alter table public.clients
  drop constraint if exists clients_status_check;

alter table public.clients
  add constraint clients_status_check
  check (status in (
    'signed_contract',
    'financing_approved',
    'partial_payment_paid',
    'welcome_call_done',
    'scheduling_installation',
    'in_installation',
    'installed',
    'reported_to_grid_operator',
    'subsidy_reported',
    'settled',
    'lost'
  ));
