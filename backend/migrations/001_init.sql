-- Wasalni (وصلني): shared schema for the passenger app, the driver app and the fleet dashboard.
create schema if not exists wasalni;

create table if not exists wasalni.users (
  id uuid primary key default gen_random_uuid(),
  role text not null check (role in ('passenger','driver','admin')),
  full_name text not null,
  email text not null,
  phone text,
  password_hash text not null,
  avatar_url text,
  status text not null default 'active' check (status in ('active','suspended')),
  email_verified_at timestamptz,
  locale text not null default 'ar',
  dark_mode boolean not null default false,
  token_version integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create unique index if not exists users_email_key on wasalni.users (lower(email));
create unique index if not exists users_phone_key on wasalni.users (phone) where phone is not null;
create index if not exists users_role_idx on wasalni.users (role);

create table if not exists wasalni.verification_codes (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references wasalni.users(id) on delete cascade,
  email text not null,
  purpose text not null check (purpose in ('verify_email','reset_password')),
  code_hash text not null,
  expires_at timestamptz not null,
  consumed_at timestamptz,
  attempts integer not null default 0,
  created_at timestamptz not null default now()
);
create index if not exists verification_codes_lookup_idx on wasalni.verification_codes (lower(email), purpose, created_at desc);

create table if not exists wasalni.refresh_tokens (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references wasalni.users(id) on delete cascade,
  token_hash text not null unique,
  expires_at timestamptz not null,
  revoked_at timestamptz,
  user_agent text,
  created_at timestamptz not null default now()
);
create index if not exists refresh_tokens_user_idx on wasalni.refresh_tokens (user_id);

create table if not exists wasalni.vehicles (
  id uuid primary key default gen_random_uuid(),
  driver_id uuid references wasalni.users(id) on delete set null,
  plate_number text not null,
  model text,
  color text,
  capacity integer not null default 14 check (capacity between 1 and 80),
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);
create unique index if not exists vehicles_plate_key on wasalni.vehicles (lower(plate_number));

create table if not exists wasalni.driver_profiles (
  user_id uuid primary key references wasalni.users(id) on delete cascade,
  vehicle_id uuid references wasalni.vehicles(id) on delete set null,
  is_online boolean not null default false,
  current_lat double precision,
  current_lng double precision,
  heading double precision,
  speed_mps double precision,
  location_updated_at timestamptz,
  rating numeric(2,1) not null default 5.0,
  total_trips integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists wasalni.driver_applications (
  id uuid primary key default gen_random_uuid(),
  driver_id uuid not null unique references wasalni.users(id) on delete cascade,
  national_id_front_url text,
  national_id_back_url text,
  license_front_url text,
  license_back_url text,
  photo_url text,
  status text not null default 'pending' check (status in ('pending','approved','rejected')),
  rejection_reason text,
  submitted_at timestamptz not null default now(),
  reviewed_at timestamptz,
  reviewed_by uuid references wasalni.users(id) on delete set null
);
create index if not exists driver_applications_status_idx on wasalni.driver_applications (status, submitted_at);

create table if not exists wasalni.bus_routes (
  id uuid primary key default gen_random_uuid(),
  code text unique,
  name text not null,
  direction text not null default 'outbound' check (direction in ('outbound','inbound')),
  color text,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists wasalni.stations (
  id uuid primary key default gen_random_uuid(),
  route_id uuid not null references wasalni.bus_routes(id) on delete cascade,
  name text not null,
  lat double precision,
  lng double precision,
  sequence integer not null,
  unique (route_id, sequence)
);
create index if not exists stations_route_idx on wasalni.stations (route_id, sequence);

create table if not exists wasalni.trips (
  id uuid primary key default gen_random_uuid(),
  route_id uuid not null references wasalni.bus_routes(id) on delete restrict,
  driver_id uuid not null references wasalni.users(id) on delete cascade,
  vehicle_id uuid references wasalni.vehicles(id) on delete set null,
  status text not null default 'scheduled' check (status in ('scheduled','active','completed','cancelled')),
  seats_total integer not null default 14 check (seats_total between 1 and 80),
  seats_taken integer not null default 0,
  current_station_id uuid references wasalni.stations(id) on delete set null,
  scheduled_for timestamptz,
  started_at timestamptz,
  ended_at timestamptz,
  created_at timestamptz not null default now()
);
create index if not exists trips_driver_idx on wasalni.trips (driver_id, status);
create index if not exists trips_status_idx on wasalni.trips (status, started_at desc);

create table if not exists wasalni.ride_requests (
  id uuid primary key default gen_random_uuid(),
  passenger_id uuid not null references wasalni.users(id) on delete cascade,
  driver_id uuid references wasalni.users(id) on delete set null,
  trip_id uuid references wasalni.trips(id) on delete set null,
  pickup_station_id uuid references wasalni.stations(id) on delete set null,
  dropoff_station_id uuid references wasalni.stations(id) on delete set null,
  pickup_label text not null,
  dropoff_label text,
  passengers_count integer not null default 1 check (passengers_count between 1 and 6),
  fare numeric(10,2) not null default 0,
  distance_km numeric(6,2),
  eta_minutes integer,
  status text not null default 'pending' check (status in ('pending','accepted','declined','expired','cancelled','completed')),
  expires_at timestamptz not null,
  responded_at timestamptz,
  boarded_at timestamptz,
  created_at timestamptz not null default now()
);
create index if not exists ride_requests_pending_idx on wasalni.ride_requests (status, expires_at);
create index if not exists ride_requests_driver_idx on wasalni.ride_requests (driver_id, status);
create index if not exists ride_requests_passenger_idx on wasalni.ride_requests (passenger_id, created_at desc);
create index if not exists ride_requests_trip_idx on wasalni.ride_requests (trip_id);

create table if not exists wasalni.chat_threads (
  id uuid primary key default gen_random_uuid(),
  ride_request_id uuid references wasalni.ride_requests(id) on delete set null,
  driver_id uuid not null references wasalni.users(id) on delete cascade,
  passenger_id uuid not null references wasalni.users(id) on delete cascade,
  last_message_at timestamptz,
  created_at timestamptz not null default now(),
  unique (driver_id, passenger_id)
);

create table if not exists wasalni.chat_messages (
  id uuid primary key default gen_random_uuid(),
  thread_id uuid not null references wasalni.chat_threads(id) on delete cascade,
  sender_id uuid not null references wasalni.users(id) on delete cascade,
  body text not null,
  sent_at timestamptz not null default now(),
  read_at timestamptz
);
create index if not exists chat_messages_thread_idx on wasalni.chat_messages (thread_id, sent_at);

create table if not exists wasalni.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references wasalni.users(id) on delete cascade,
  type text not null,
  title text not null,
  body text not null,
  data jsonb not null default '{}'::jsonb,
  read_at timestamptz,
  created_at timestamptz not null default now()
);
create index if not exists notifications_user_idx on wasalni.notifications (user_id, created_at desc);
create index if not exists notifications_unread_idx on wasalni.notifications (user_id) where read_at is null;

create table if not exists wasalni.driver_locations (
  id bigserial primary key,
  driver_id uuid not null references wasalni.users(id) on delete cascade,
  trip_id uuid references wasalni.trips(id) on delete set null,
  lat double precision not null,
  lng double precision not null,
  heading double precision,
  speed_mps double precision,
  recorded_at timestamptz not null default now()
);
create index if not exists driver_locations_driver_idx on wasalni.driver_locations (driver_id, recorded_at desc);

create table if not exists wasalni.uploads (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid references wasalni.users(id) on delete set null,
  filename text not null,
  stored_name text not null,
  mime_type text not null,
  byte_size integer not null,
  url text not null,
  created_at timestamptz not null default now()
);

create table if not exists wasalni.audit_log (
  id bigserial primary key,
  actor_id uuid references wasalni.users(id) on delete set null,
  action text not null,
  entity text not null,
  entity_id text,
  details jsonb,
  created_at timestamptz not null default now()
);
