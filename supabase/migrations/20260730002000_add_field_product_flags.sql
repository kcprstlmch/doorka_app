insert into public.product_categories (slug, name, sort_order)
values ('oznaczenia', 'Oznaczenia', 40)
on conflict (slug) do update
set name = excluded.name,
    sort_order = excluded.sort_order;

with category as (
  select id from public.product_categories where slug = 'oznaczenia'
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
  ((select id from category), 'zadowolony', 'Zadowolony', 'happy', '#2F9E44', true, 10),
  ((select id from category), 'wazne', 'Ważne', 'important', '#C23B22', true, 20)
on conflict (slug) do update
set category_id = excluded.category_id,
    name = excluded.name,
    icon_key = excluded.icon_key,
    color_hex = excluded.color_hex,
    is_default = excluded.is_default,
    sort_order = excluded.sort_order;
