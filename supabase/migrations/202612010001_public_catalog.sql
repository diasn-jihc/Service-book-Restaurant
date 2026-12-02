-- Allow unauthenticated visitors to browse the public restaurant catalog.
-- Sensitive review author and live table occupancy fields remain private.
drop policy if exists restaurants_read_public_catalog on public.restaurants;
create policy restaurants_read_public_catalog on public.restaurants
  for select to anon using (true);

drop policy if exists tables_read_public_catalog on public.dining_tables;
create policy tables_read_public_catalog on public.dining_tables
  for select to anon using (true);

drop policy if exists dishes_read_public_catalog on public.dishes;
create policy dishes_read_public_catalog on public.dishes
  for select to anon using (true);

drop policy if exists reviews_read_public_catalog on public.reviews;
create policy reviews_read_public_catalog on public.reviews
  for select to anon using (true);

revoke all on public.restaurants, public.dining_tables, public.dishes,
  public.reviews from anon;
grant select (id, name, city, address, twogis_url, description, cuisine,
  phone, open_minutes, close_minutes, photos) on public.restaurants to anon;
grant select (id, restaurant_id, number, seats, zone)
  on public.dining_tables to anon;
grant select (id, restaurant_id, name, price, category, description, available)
  on public.dishes to anon;
grant select (id, restaurant_id, stars, text, created_at)
  on public.reviews to anon;
