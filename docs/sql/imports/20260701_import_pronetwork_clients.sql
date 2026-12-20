-- Import klientow z pliku "Klienci PRO-NETWORK.xlsx" do sekcji W realizacji.
-- Uruchom recznie w Supabase SQL Editor.
--
-- Bezpieczenstwo:
-- - import dodaje tylko rekordy do public.clients,
-- - nie tworzy ani nie zmienia kontaktow,
-- - nie ustawia source_contact_id, bo arkusz nie ma telefonu do pewnego laczenia,
-- - telefony i brakujace adresy zostaja puste do uzupelnienia w aplikacji,
-- - produkty zostaja w oryginalnym nazewnictwie z arkusza.
--
-- Import przypisuje rekordy do konta kcprstlmch@gmail.com.
-- Jesli konto nie istnieje w auth.users, import niczego nie doda.

with import_owner as (
  select id as agent_id
  from auth.users
  where lower(email) = 'kcprstlmch@gmail.com'
  limit 1
),
source_rows as (
  select *
  from (
    values
      (
        '2026-01-15'::date,
        'Jan Spiec',
        '',
        'Luboszyce Małe 27, 56-209',
        'Rozbudowa',
        34500.00::numeric,
        10929.78::numeric,
        'finansowanie',
        '3kWp',
        'VAT produkt: 8%; cena z kalkulatora: 24903.12; marża na produkcie: 9596.88; marża netto: 8886.00; VAT marży: 23%; wkład własny: nie; do podziału: nie.'
      ),
      (
        '2026-02-12'::date,
        'Wiesław Roman',
        '',
        '',
        'Magazyn energii',
        32000.00::numeric,
        8272.98::numeric,
        'finansowanie',
        '5kW',
        'VAT produkt: 8%; cena z kalkulatora: 25274.00; marża na produkcie: 7264.08; marża netto: 6726.00; VAT marży: 23%; wkład własny: nie; do podziału: tak; agent w podziale: Małgorzata Skowron; udział: 0.5; kwota podziału: 3363.00.'
      ),
      (
        '2026-02-14'::date,
        'Gabriel Monkiewicz',
        '',
        '',
        'Magazyn energii',
        32000.00::numeric,
        9982.68::numeric,
        'finansowanie',
        '5kW',
        'VAT produkt: 8%; cena z kalkulatora: 23234.72; marża na produkcie: 8765.28; marża netto: 8116.00; VAT marży: 23%; wkład własny: nie; do podziału: nie.'
      ),
      (
        '2026-02-19'::date,
        'Dorota Mesjasz-Dudek',
        '',
        '',
        'Magazyn energii',
        32500.00::numeric,
        12146.25::numeric,
        'finansowanie',
        '5kW',
        'VAT produkt: 8%; cena z kalkulatora: 22625.00; marża na produkcie: 10665.00; marża netto: 9875.00; VAT marży: 23%; wkład własny: nie; do podziału: nie.'
      ),
      (
        '2026-03-25'::date,
        'Wiesława Piłko',
        '',
        '',
        'Magazyn energii',
        37215.00::numeric,
        7380.00::numeric,
        'finansowanie',
        '10kW',
        'VAT produkt: 8%; cena z kalkulatora: 31215.00; marża na produkcie: 6480.00; marża netto: 6000.00; VAT marży: 23%; wkład własny: nie; do podziału: nie.'
      ),
      (
        '2026-04-25'::date,
        'Bogdan Malek',
        '',
        '',
        'Eternit',
        28000.00::numeric,
        9225.00::numeric,
        'finansowanie',
        '45m2',
        'VAT produkt: 8%; cena z kalkulatora: 20500.00; marża na produkcie: 8100.00; marża netto: 7500.00; VAT marży: 23%; wkład własny: tak; kwota wkładu: 1000.00; do podziału: nie.'
      ),
      (
        '2026-05-05'::date,
        'Alicja Cioć',
        '',
        '',
        'Magazyn energii',
        36000.00::numeric,
        6565.74::numeric,
        'finansowanie',
        '15kW',
        'VAT produkt: 8%; cena z kalkulatora: 30662.00; marża na produkcie: 5765.04; marża netto: 5338.00; VAT marży: 23%; wkład własny: nie; do podziału: nie.'
      ),
      (
        '2026-05-08'::date,
        'Mariusz Zapiór',
        '',
        '',
        'PV + ME',
        47217.00::numeric,
        2460.00::numeric,
        'finansowanie',
        '6kW + 16kW',
        'VAT produkt: 8%; cena z kalkulatora: 45217.00; marża na produkcie: 2160.00; marża netto: 2000.00; VAT marży: 23%; wkład własny: nie; do podziału: nie.'
      ),
      (
        '2026-06-26'::date,
        'Stanisław Chrzanowski',
        '',
        'Nowa Kuźnia 35',
        'Magazyn energii',
        36000.00::numeric,
        8843.47::numeric,
        'finansowanie',
        '10kW',
        'VAT produkt: 8%; cena z kalkulatora: 28235.00; marża na produkcie: 7765.00; marża netto: 7189.81; VAT marży: 23%; wkład własny: nie; do podziału: tak; agent w podziale: Kazimierz Skowron; udział: 0.5; kwota podziału: 3594.91.'
      )
  ) as rows(
    contract_signed_at,
    client_name,
    phone,
    installation_address,
    product_name,
    gross_amount,
    commission_amount,
    execution_method,
    product_size,
    raw_note
  )
)
insert into public.clients (
  agent_id,
  source_contact_id,
  client_name,
  phone,
  correspondence_address,
  installation_address,
  product_name,
  contract_signed_at,
  gross_amount,
  commission_amount,
  execution_method,
  payment_method,
  status,
  client_process_note
)
select
  import_owner.agent_id,
  null,
  source_rows.client_name,
  source_rows.phone,
  source_rows.installation_address,
  source_rows.installation_address,
  source_rows.product_name,
  source_rows.contract_signed_at,
  source_rows.gross_amount,
  source_rows.commission_amount,
  source_rows.execution_method,
  'Finansowanie',
  'signed_contract',
  concat(
    'Import PRO-NETWORK. Moc/rozmiar: ',
    source_rows.product_size,
    '. ',
    source_rows.raw_note
  )
from source_rows
cross join import_owner
where not exists (
  select 1
  from public.clients existing
  where existing.agent_id = import_owner.agent_id
    and existing.client_name = source_rows.client_name
    and existing.contract_signed_at = source_rows.contract_signed_at
    and existing.gross_amount = source_rows.gross_amount
    and existing.product_name = source_rows.product_name
);
