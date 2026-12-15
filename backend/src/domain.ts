import { q, one } from './db';
import { env } from './env';
import { minutesAgo } from './util';

/* ---------------- notifications ---------------- */

export async function notify(
  userId: string,
  input: { type: string; title: string; body: string; data?: Record<string, unknown> },
): Promise<void> {
  await q(
    `insert into wasalni.notifications (user_id, type, title, body, data) values ($1,$2,$3,$4,$5::jsonb)`,
    [userId, input.type, input.title, input.body, JSON.stringify(input.data ?? {})],
  );
}

/* ---------------- ride request lifecycle ---------------- */

/** A request nobody answered in time is expired, not left pending forever. */
export async function expireStaleRequests(): Promise<number> {
  const rows = await q<{ id: string; passenger_id: string }>(
    `update wasalni.ride_requests
        set status = 'expired'
      where status = 'pending' and expires_at < now()
      returning id, passenger_id`,
  );
  for (const row of rows) {
    await notify(row.passenger_id, {
      type: 'ride_request_expired',
      title: 'انتهى وقت الطلب',
      body: 'لا يوجد سائق متاح الآن. جرّب طلب رحلة تانية.',
      data: { ride_request_id: row.id },
    });
  }
  return rows.length;
}

export interface RideRequestDto {
  id: string;
  status: string;
  passenger: { id: string; full_name: string; phone: string | null; avatar_url: string | null; role: string };
  driver: { id: string; full_name: string; avatar_url: string | null } | null;
  pickup: { station_id: string | null; label: string };
  dropoff: { station_id: string | null; label: string | null };
  passengers_count: number;
  fare: number;
  distance_km: number | null;
  eta_minutes: number | null;
  created_at: string;
  minutes_ago: number | null;
  expires_at: string;
  expires_in_seconds: number;
  responded_at: string | null;
  boarded_at: string | null;
  trip_id: string | null;
}

const RIDE_REQUEST_SELECT = `
  select r.id, r.status, r.passengers_count, r.fare, r.distance_km, r.eta_minutes,
         r.created_at, r.expires_at, r.responded_at, r.boarded_at, r.trip_id,
         r.pickup_station_id, r.pickup_label, r.dropoff_station_id, r.dropoff_label,
         p.id as passenger_id, p.full_name as passenger_name, p.phone as passenger_phone,
         p.avatar_url as passenger_avatar, p.role as passenger_role,
         d.id as driver_id, d.full_name as driver_name, d.avatar_url as driver_avatar
    from wasalni.ride_requests r
    join wasalni.users p on p.id = r.passenger_id
    left join wasalni.users d on d.id = r.driver_id
`;

export function rideRequestDto(row: any): RideRequestDto {
  return {
    id: row.id,
    status: row.status,
    passenger: {
      id: row.passenger_id,
      full_name: row.passenger_name,
      phone: row.passenger_phone ?? null,
      avatar_url: row.passenger_avatar ?? null,
      role: row.passenger_role,
    },
    driver: row.driver_id ? { id: row.driver_id, full_name: row.driver_name, avatar_url: row.driver_avatar ?? null } : null,
    pickup: { station_id: row.pickup_station_id ?? null, label: row.pickup_label },
    dropoff: { station_id: row.dropoff_station_id ?? null, label: row.dropoff_label ?? null },
    passengers_count: Number(row.passengers_count),
    fare: Number(row.fare),
    distance_km: row.distance_km === null ? null : Number(row.distance_km),
    eta_minutes: row.eta_minutes === null ? null : Number(row.eta_minutes),
    created_at: new Date(row.created_at).toISOString(),
    minutes_ago: minutesAgo(row.created_at),
    expires_at: new Date(row.expires_at).toISOString(),
    expires_in_seconds: Math.max(0, Math.round((new Date(row.expires_at).getTime() - Date.now()) / 1000)),
    responded_at: row.responded_at ? new Date(row.responded_at).toISOString() : null,
    boarded_at: row.boarded_at ? new Date(row.boarded_at).toISOString() : null,
    trip_id: row.trip_id ?? null,
  };
}

export async function loadRideRequest(id: string): Promise<RideRequestDto | null> {
  const row = await one<any>(`${RIDE_REQUEST_SELECT} where r.id = $1`, [id]);
  return row ? rideRequestDto(row) : null;
}

export async function listRideRequests(where: string, params: unknown[], order = 'r.created_at desc', limit = 50): Promise<RideRequestDto[]> {
  const rows = await q<any>(`${RIDE_REQUEST_SELECT} ${where} order by ${order} limit ${Number(limit)}`, params);
  return rows.map(rideRequestDto);
}

/* ---------------- trips ---------------- */

const TRIP_SELECT = `
  select t.id, t.status, t.seats_total, t.seats_taken, t.scheduled_for, t.started_at, t.ended_at,
         t.created_at, t.current_station_id,
         rt.id as route_id, rt.name as route_name, rt.code as route_code, rt.direction as route_direction, rt.color as route_color,
         d.id as driver_id, d.full_name as driver_name, d.phone as driver_phone, d.avatar_url as driver_avatar,
         v.id as vehicle_id, v.plate_number, v.model as vehicle_model, v.color as vehicle_color, v.capacity,
         dp.current_lat, dp.current_lng, dp.heading, dp.location_updated_at, dp.is_online, dp.rating as driver_rating
    from wasalni.trips t
    join wasalni.bus_routes rt on rt.id = t.route_id
    join wasalni.users d on d.id = t.driver_id
    left join wasalni.vehicles v on v.id = t.vehicle_id
    left join wasalni.driver_profiles dp on dp.user_id = t.driver_id
`;

export function tripDto(row: any) {
  return {
    id: row.id,
    status: row.status,
    route: { id: row.route_id, name: row.route_name, code: row.route_code, direction: row.route_direction, color: row.route_color },
    driver: {
      id: row.driver_id,
      full_name: row.driver_name,
      phone: row.driver_phone ?? null,
      avatar_url: row.driver_avatar ?? null,
      is_online: row.is_online ?? false,
      rating: row.driver_rating === null || row.driver_rating === undefined ? null : Number(row.driver_rating),
    },
    vehicle: row.vehicle_id
      ? { id: row.vehicle_id, plate_number: row.plate_number, model: row.vehicle_model, color: row.vehicle_color, capacity: Number(row.capacity) }
      : null,
    seats_total: Number(row.seats_total),
    seats_available: Math.max(0, Number(row.seats_total) - Number(row.seats_taken)),
    seats_taken: Number(row.seats_taken),
    current_station_id: row.current_station_id ?? null,
    location:
      row.current_lat === null || row.current_lat === undefined
        ? null
        : {
            lat: Number(row.current_lat),
            lng: Number(row.current_lng),
            heading: row.heading === null ? null : Number(row.heading),
            updated_at: row.location_updated_at ? new Date(row.location_updated_at).toISOString() : null,
            stale: row.location_updated_at ? Date.now() - new Date(row.location_updated_at).getTime() > 120_000 : true,
          },
    scheduled_for: row.scheduled_for ? new Date(row.scheduled_for).toISOString() : null,
    started_at: row.started_at ? new Date(row.started_at).toISOString() : null,
    ended_at: row.ended_at ? new Date(row.ended_at).toISOString() : null,
    created_at: new Date(row.created_at).toISOString(),
  };
}

export async function loadTrip(id: string) {
  const row = await one<any>(`${TRIP_SELECT} where t.id = $1`, [id]);
  return row ? tripDto(row) : null;
}

export async function listTrips(where: string, params: unknown[], order = 't.created_at desc', limit = 50) {
  const rows = await q<any>(`${TRIP_SELECT} ${where} order by ${order} limit ${Number(limit)}`, params);
  return rows.map(tripDto);
}

/* ---------------- geo ---------------- */

export function haversineKm(a: { lat: number; lng: number }, b: { lat: number; lng: number }): number {
  const R = 6371;
  const dLat = ((b.lat - a.lat) * Math.PI) / 180;
  const dLng = ((b.lng - a.lng) * Math.PI) / 180;
  const lat1 = (a.lat * Math.PI) / 180;
  const lat2 = (b.lat * Math.PI) / 180;
  const h = Math.sin(dLat / 2) ** 2 + Math.cos(lat1) * Math.cos(lat2) * Math.sin(dLng / 2) ** 2;
  return Math.round(2 * R * Math.asin(Math.sqrt(h)) * 100) / 100;
}

/** Rough city-bus estimate: 18 km/h average plus dwell time. */
export function estimateEtaMinutes(distanceKm: number): number {
  return Math.max(1, Math.round((distanceKm / 18) * 60));
}

export function fareFor(distanceKm: number, passengers = 1): number {
  const base = 5;
  const perKm = 2.5;
  return Math.round((base + perKm * distanceKm) * passengers * 100) / 100;
}

export const rideRequestTtl = () => env.rideRequestTtlSeconds;

/// The routing engine's own travel time between two points, in minutes, or null
/// when it cannot answer. Used for ETA and for what a stretch "should" have taken.
export async function roadMinutes(
  from: { lat: number; lng: number },
  to: { lat: number; lng: number },
): Promise<number | null> {
  const url = `https://router.project-osrm.org/route/v1/driving/${from.lng},${from.lat};${to.lng},${to.lat}?overview=false&steps=false`;
  try {
    const response = await fetch(url, { signal: AbortSignal.timeout(6000) });
    const body: any = await response.json();
    if (body?.code !== 'Ok' || !body.routes?.length) return null;
    return body.routes[0].duration / 60;
  } catch {
    return null;
  }
}

/// Stores what the road graph expected for one stretch and what it actually took,
/// bucketed by hour and day type: the table the ETA learns from.
export async function recordSegment(input: {
  routeId: string;
  tripId: string;
  fromStationId: string;
  toStationId: string;
  expectedMinutes: number;
  actualMinutes: number;
  at?: Date;
}): Promise<void> {
  // A stretch that took a tenth of the expected time, or ten times it, is a
  // GPS artifact rather than traffic: it would poison the learned ratio, so it
  // is not recorded at all.
  const ratio = input.expectedMinutes > 0 ? input.actualMinutes / input.expectedMinutes : 0;
  if (!(ratio >= 0.3 && ratio <= 4)) return;
  const at = input.at ?? new Date();
  const hour = at.getHours();
  const dayType = [0, 6].includes(at.getDay()) ? 'weekend' : 'weekday';
  await q(
    `insert into wasalni.segment_observations
       (route_id, trip_id, from_station_id, to_station_id, hour_of_day, day_type, expected_minutes, actual_minutes)
     values ($1,$2,$3,$4,$5,$6,$7,$8)`,
    [input.routeId, input.tripId, input.fromStationId, input.toStationId, hour, dayType, input.expectedMinutes, input.actualMinutes],
  );
}

/// The learned ratio for a set of stretches at this hour and day type, or null
/// when nothing has been recorded for them yet. The caller decides how many
/// observations it takes to trust the number, and the count comes back with it
/// so the payload can say how thin the evidence is.
export async function historyFactor(
  pairs: { fromStationId: string; toStationId: string }[],
  at: Date = new Date(),
): Promise<{ factor: number; samples: number } | null> {
  if (!pairs.length) return null;
  const hour = at.getHours();
  const dayType = [0, 6].includes(at.getDay()) ? 'weekend' : 'weekday';
  const fromIds = pairs.map((p) => p.fromStationId);
  const toIds = pairs.map((p) => p.toStationId);
  const row = await one<any>(
    `select avg(actual_minutes / nullif(expected_minutes, 0)) as ratio, count(*)::int as samples
       from wasalni.segment_observations
      where hour_of_day = $1 and day_type = $2
        and from_station_id = any($3::uuid[]) and to_station_id = any($4::uuid[])`,
    [hour, dayType, fromIds, toIds],
  );
  const samples = Number(row?.samples ?? 0);
  if (samples < 1 || row?.ratio === null || row?.ratio === undefined) return null;
  return { factor: Number(row.ratio), samples };
}
