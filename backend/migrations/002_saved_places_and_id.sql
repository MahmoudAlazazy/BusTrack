-- Per-user saved places (passenger app) and the ID photo kept from registration.
create table if not exists wasalni.saved_places (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references wasalni.users(id) on delete cascade,
  label text not null,
  address text not null,
  lat double precision,
  lng double precision,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists saved_places_user_idx on wasalni.saved_places (user_id, created_at);

alter table wasalni.users add column if not exists id_image_url text;
