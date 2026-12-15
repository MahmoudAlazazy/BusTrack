-- What the road graph expected for a stretch of route, and what it actually took,
-- bucketed by hour and day type. This is the table the ETA learns from.
create table if not exists wasalni.segment_observations (
  id bigserial primary key,
  route_id uuid not null references wasalni.bus_routes(id) on delete cascade,
  trip_id uuid references wasalni.trips(id) on delete set null,
  from_station_id uuid not null references wasalni.stations(id) on delete cascade,
  to_station_id uuid not null references wasalni.stations(id) on delete cascade,
  hour_of_day int not null check (hour_of_day between 0 and 23),
  day_type text not null check (day_type in ('weekday', 'weekend')),
  expected_minutes numeric not null,
  actual_minutes numeric not null,
  created_at timestamptz not null default now()
);
create index if not exists segment_obs_lookup_idx
  on wasalni.segment_observations (from_station_id, to_station_id, hour_of_day, day_type);
