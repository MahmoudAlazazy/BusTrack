-- The road-following line for each route, as [[lat, lng], ...], so the app can
-- draw the whole line instead of joining the stops with straight segments.
alter table wasalni.bus_routes add column if not exists shape jsonb;
