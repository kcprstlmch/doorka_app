create table if not exists public.product_categories (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique,
  name text not null,
  sort_order integer not null default 0,
  created_at timestamptz not null default now()
);

create table if not exists public.product_definitions (
  id uuid primary key default gen_random_uuid(),
  category_id uuid not null references public.product_categories(id) on delete cascade,
  slug text not null unique,
  name text not null,
  icon_key text not null,
  color_hex text not null,
  is_default boolean not null default true,
  sort_order integer not null default 0,
  created_at timestamptz not null default now()
);

create table if not exists public.field_address_products (
  id uuid primary key default gen_random_uuid(),
  agent_id uuid not null references auth.users(id) on delete cascade,
  product_id uuid not null references public.product_definitions(id) on delete cascade,
  latitude double precision not null,
  longitude double precision not null,
  map_address text not null,
  created_at timestamptz not null default now(),
  unique(agent_id, product_id, map_address)
);

alter table public.product_categories enable row level security;
alter table public.product_definitions enable row level security;
alter table public.field_address_products enable row level security;

drop policy if exists "Anyone can read product categories" on public.product_categories;
create policy "Anyone can read product categories"
on public.product_categories for select
to authenticated
using (true);

drop policy if exists "Anyone can read product definitions" on public.product_definitions;
create policy "Anyone can read product definitions"
on public.product_definitions for select
to authenticated
using (true);

drop policy if exists "Agents can read own field products" on public.field_address_products;
create policy "Agents can read own field products"
on public.field_address_products for select
to authenticated
using (auth.uid() = agent_id);

drop policy if exists "Agents can add own field products" on public.field_address_products;
create policy "Agents can add own field products"
on public.field_address_products for insert
to authenticated
with check (auth.uid() = agent_id);

drop policy if exists "Agents can remove own field products" on public.field_address_products;
create policy "Agents can remove own field products"
on public.field_address_products for delete
to authenticated
using (auth.uid() = agent_id);

insert into public.product_categories (slug, name, sort_order)
values
  ('dofinansowania', 'Dofinansowania', 10),
  ('prawo', 'Prawo', 20),
  ('zdrowie', 'Zdrowie', 30)
on conflict (slug) do update
set name = excluded.name,
    sort_order = excluded.sort_order;

with categories as (
  select id, slug from public.product_categories
)
insert into public.product_definitions (
  category_id,
  slug,
  name,
  icon_key,
  color_hex,
  is_default,
  sort_order
)
values
  ((select id from categories where slug = 'dofinansowania'), 'fotowoltaika', 'Fotowoltaika', 'solar', '#1BAE9F', true, 10),
  ((select id from categories where slug = 'dofinansowania'), 'magazyn_energii', 'Magazyn energii', 'battery', '#2F9E44', true, 20),
  ((select id from categories where slug = 'dofinansowania'), 'pompa_ciepla', 'Pompa ciepła', 'heat_pump', '#F0C44A', true, 30),
  ((select id from categories where slug = 'dofinansowania'), 'eternit', 'Eternit', 'roof', '#3A3A3A', true, 40),
  ((select id from categories where slug = 'dofinansowania'), 'upsell', 'UPSELL', 'solar_plus', '#1BAE9F', true, 50),
  ((select id from categories where slug = 'prawo'), 'sluzebnosc_przesylowa', 'Służebność przesyłowa', 'powerline', '#6D6A75', true, 10),
  ((select id from categories where slug = 'prawo'), 'szkody_gornicze', 'Szkody górnicze', 'cracked_mountain', '#3A3A3A', true, 20),
  ((select id from categories where slug = 'zdrowie'), 'swiadczenia_zdrowotne', 'Świadczenia zdrowotne', 'health_document', '#2F8F83', true, 10)
on conflict (slug) do update
set category_id = excluded.category_id,
    name = excluded.name,
    icon_key = excluded.icon_key,
    color_hex = excluded.color_hex,
    is_default = excluded.is_default,
    sort_order = excluded.sort_order;
