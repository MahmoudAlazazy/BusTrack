-- The drawn line belongs to the ordered station list the trip actually runs,
-- not to the route in the abstract: a changed sequence gets its own line.
create table if not exists wasalni.route_shapes (
  station_ids text primary key,
  shape jsonb not null,
  updated_at timestamptz not null default now()
);
