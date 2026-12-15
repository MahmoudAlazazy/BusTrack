-- What the passenger gives the driver at the end of a ride.
create table if not exists wasalni.trip_ratings (
  id uuid primary key default gen_random_uuid(),
  trip_id uuid not null references wasalni.trips(id) on delete cascade,
  passenger_id uuid not null references wasalni.users(id) on delete cascade,
  driver_id uuid not null references wasalni.users(id) on delete cascade,
  stars int not null check (stars between 1 and 5),
  comment text,
  created_at timestamptz not null default now(),
  unique (trip_id, passenger_id)
);
create index if not exists trip_ratings_driver_idx on wasalni.trip_ratings (driver_id, created_at desc);
