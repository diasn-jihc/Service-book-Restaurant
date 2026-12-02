-- Optional link to a restaurant's verified 2GIS listing.
alter table public.restaurants
  add column if not exists twogis_url text not null default '';
