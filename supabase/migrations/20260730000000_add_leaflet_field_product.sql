insert into public.product_categories (slug, name, sort_order)
values ('dofinansowania', 'Dofinansowania', 10)
on conflict (slug) do update
set name = excluded.name,
    sort_order = excluded.sort_order;

with category as (
  select id from public.product_categories where slug = 'dofinansowania'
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
  ((select id from category), 'karteczka', 'Karteczka', 'leaflet', '#E3B341', true, 60)
on conflict (slug) do update
set name = excluded.name,
    icon_key = excluded.icon_key,
    color_hex = excluded.color_hex,
    is_default = excluded.is_default,
    sort_order = excluded.sort_order;
