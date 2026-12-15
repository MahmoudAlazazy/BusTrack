import { z } from 'zod';
import { route } from '../http';
import { one, q, tx } from '../db';
import { badRequest, conflict, forbidden, notFound } from '../util';
import { list, pagination } from '../util';
import {
  estimateEtaMinutes,
  expireStaleRequests,
  fareFor,
  haversineKm,
  historyFactor,
  listRideRequests,
  listTrips,
  loadRideRequest,
  loadTrip,
  notify,
  rideRequestTtl,
} from '../domain';

route({
  method: 'get',
  path: '/api/passenger/places',
  tag: 'Passenger',
  summary: 'My saved places',
  auth: 'passenger',
  handler: async ({ user }) => {
    const rows = await q<any>(
      `select id, label, address, lat, lng, created_at from wasalni.saved_places where user_id = $1 order by created_at`,
      [user!.id],
    );
    return {
      items: rows.map((r) => ({
        id: r.id,
        label: r.label,
        address: r.address,
        lat: r.lat === null ? null : Number(r.lat),
        lng: r.lng === null ? null : Number(r.lng),
        created_at: r.created_at,
      })),
    };
  },
});

route({
  method: 'post',
  path: '/api/passenger/places',
  tag: 'Passenger',
  summary: 'Save a place',
  auth: 'passenger',
  body: z.object({
    label: z.string().trim().min(1).max(60),
    address: z.string().trim().min(3).max(300),
    lat: z.number().min(-90).max(90).optional(),
    lng: z.number().min(-180).max(180).optional(),
  }),
  handler: async ({ user, body }) => {
    const count = await one<{ count: string }>(`select count(*)::text as count from wasalni.saved_places where user_id = $1`, [user!.id]);
    if (Number(count?.count ?? 0) >= 20) throw badRequest('الحد ٢٠ مكان محفوظ', 'too_many_places');
    const row = await one<any>(
      `insert into wasalni.saved_places (user_id, label, address, lat, lng) values ($1,$2,$3,$4,$5)
       returning id, label, address, lat, lng, created_at`,
      [user!.id, body.label, body.address, body.lat ?? null, body.lng ?? null],
    );
    return {
      id: row!.id,
      label: row!.label,
      address: row!.address,
      lat: row!.lat === null ? null : Number(row!.lat),
      lng: row!.lng === null ? null : Number(row!.lng),
      created_at: row!.created_at,
    };
  },
});

route({
  method: 'patch',
  path: '/api/passenger/places/:id',
  tag: 'Passenger',
  summary: 'Rename or move a saved place',
  auth: 'passenger',
  params: z.object({ id: z.string().uuid() }),
  body: z.object({
    label: z.string().trim().min(1).max(60).optional(),
    address: z.string().trim().min(3).max(300).optional(),
    lat: z.number().min(-90).max(90).nullable().optional(),
    lng: z.number().min(-180).max(180).nullable().optional(),
  }),
  handler: async ({ user, params, body }) => {
    const row = await one<any>(
      `update wasalni.saved_places set
         label = coalesce($3, label),
         address = coalesce($4, address),
         lat = coalesce($5, lat),
         lng = coalesce($6, lng),
         updated_at = now()
       where id = $1 and user_id = $2
       returning id, label, address, lat, lng, created_at`,
      [params.id, user!.id, body.label ?? null, body.address ?? null, body.lat ?? null, body.lng ?? null],
    );
    if (!row) throw notFound('المكان غير موجود');
    return {
      id: row.id,
      label: row.label,
      address: row.address,
      lat: row.lat === null ? null : Number(row.lat),
      lng: row.lng === null ? null : Number(row.lng),
      created_at: row.created_at,
    };
  },
});

route({
  method: 'delete',
  path: '/api/passenger/places/:id',
  tag: 'Passenger',
  summary: 'Delete a saved place',
  auth: 'passenger',
  params: z.object({ id: z.string().uuid() }),
  handler: async ({ user, params }) => {
    const row = await one(`delete from wasalni.saved_places where id = $1 and user_id = $2 returning id`, [params.id, user!.id]);
    if (!row) throw notFound('المكان غير موجود');
    return { deleted: true, id: params.id };
  },
});

route({
  method: 'get',
  path: '/api/passenger/home',
  tag: 'Passenger',
  summary: 'Home screen: my live request, buses on the road, unread count',
  auth: 'passenger',
  handler: async ({ user }) => {
    await expireStaleRequests();
    const activeRequest = (await listRideRequests(
      `where r.passenger_id = $1 and r.status in ('pending','accepted')`,
      [user!.id],
      'r.created_at desc',
      1,
    ))[0] ?? null;
    const buses = await listTrips(`where t.status = 'active'`, [], 't.started_at desc', 20);
    const unread = await one<{ count: string }>(`select count(*)::text as count from wasalni.notifications where user_id = $1 and read_at is null`, [user!.id]);
    const rides = await one<{ count: string }>(`select count(*)::text as count from wasalni.ride_requests where passenger_id = $1 and status = 'completed'`, [user!.id]);
    const routes = await q<any>(`select id, code, name, direction, color from wasalni.bus_routes where is_active order by name`);
    return {
      active_request: activeRequest,
      buses,
      routes: routes.map((r) => ({ id: r.id, code: r.code, name: r.name, direction: r.direction, color: r.color })),
      unread_notifications: Number(unread?.count ?? 0),
      completed_rides: Number(rides?.count ?? 0),
    };
  },
});

route({
  method: 'get',
  path: '/api/passenger/trips',
  tag: 'Passenger',
  summary: 'Trips I can join, with the live bus position',
  auth: 'passenger',
  query: z.object({ route_id: z.string().uuid().optional(), status: z.enum(['active', 'scheduled', 'completed']).optional() }),
  handler: async ({ query }) => {
    const where: string[] = [];
    const params: unknown[] = [];
    if (query.route_id) {
      params.push(query.route_id);
      where.push(`t.route_id = $${params.length}`);
    }
    params.push(query.status ?? 'active');
    where.push(`t.status = $${params.length}`);
    return { items: await listTrips(where.length ? `where ${where.join(' and ')}` : '', params, 't.started_at desc', 50) };
  },
});

route({
  method: 'get',
  path: '/api/passenger/trips/:id',
  tag: 'Passenger',
  summary: 'One trip: bus, driver, seats, stations, and my request on it',
  auth: 'passenger',
  params: z.object({ id: z.string().uuid() }),
  handler: async ({ user, params }) => {
    const trip = await loadTrip(params.id);
    if (!trip) throw notFound('الرحلة غير موجودة');
    const stations = await q<any>(`select id, name, lat, lng, sequence from wasalni.stations where route_id = $1 order by sequence`, [trip.route.id]);
    const myRequest = (await listRideRequests(`where r.trip_id = $1 and r.passenger_id = $2`, [params.id, user!.id], 'r.created_at desc', 1))[0] ?? null;
    return {
      ...trip,
      stations: stations.map((s) => ({ id: s.id, name: s.name, lat: s.lat === null ? null : Number(s.lat), lng: s.lng === null ? null : Number(s.lng), sequence: Number(s.sequence) })),
      my_request: myRequest,
    };
  },
});

/// The tracking payload the app and the dashboard read: the trip, the bus, the
/// driver, the distance and ETA to my pickup, the station the bus is at and how
/// much of the line is left.
async function trackingPayload(tripId: string, passengerId: string) {
  const trip = await loadTrip(tripId);
  if (!trip) throw notFound('الرحلة غير موجودة');
  const myRequest = (await listRideRequests(
    `where r.trip_id = $1 and r.passenger_id = $2 and r.status in ('pending','accepted')`,
    [tripId, passengerId],
    'r.created_at desc',
    1,
  ))[0] ?? null;
  let pickup: { lat: number; lng: number } | null = null;
  if (myRequest?.pickup.station_id) {
    const station = await one<any>(`select lat, lng from wasalni.stations where id = $1`, [myRequest.pickup.station_id]);
    if (station && station.lat !== null) pickup = { lat: Number(station.lat), lng: Number(station.lng) };
  }
  const distance = trip.location && pickup ? haversineKm(trip.location, pickup) : null;
  const stations = await q<any>(
    `select id, name, lat, lng, sequence from wasalni.stations where route_id = $1 order by sequence`,
    [trip.route.id],
  );
  const currentIndex = stations.findIndex((s) => s.id === trip.current_station_id);
  const routeShape = await shapeForStations(stations);

  // Both ETAs come from the road graph and are corrected by how this trip is
  // actually running, the way a routing engine plus a traffic model would.
  const withCoords = stations.filter((s) => s.lat !== null && s.lng !== null);
  const bus = trip.location ? { lat: Number(trip.location.lat), lng: Number(trip.location.lng) } : null;
  const pickupIndex = pickup
    ? withCoords.findIndex((s) => Math.abs(Number(s.lat) - pickup!.lat) < 1e-6 && Math.abs(Number(s.lng) - pickup!.lng) < 1e-6)
    : -1;
  const destination = withCoords.length ? withCoords[withCoords.length - 1] : null;
  const updatedAt = (trip.location as any)?.updated_at ?? null;
  const stale = !updatedAt || (Date.now() - new Date(updatedAt).getTime()) / 1000 > STALE_LOCATION_SECONDS;
  const toPickup = bus && pickup ? await roadLeg([bus, pickup]) : null;
  const toDestination = bus && destination ? await roadLeg([bus, destination]) : null;
  const speed = bus && !stale ? await gpsSpeedKmh(trip.driver.id) : null;
  const alongToPickup = bus && pickup && routeShape ? distanceAlongShape(routeShape, bus, pickup) : null;
  const alongToDestination = bus && destination && routeShape ? distanceAlongShape(routeShape, bus, destination) : null;
  const drivenExpected = trip.started_at && withCoords.length && bus
    ? (await roadLeg([withCoords[0], bus]))?.durationMinutes ?? null
    : null;
  const drivenActual = trip.started_at ? (Date.now() - new Date(trip.started_at).getTime()) / 60000 : null;
  const liveFactor = trafficFactor(drivenExpected, drivenActual);
  const stopsBeforePickup = pickupIndex >= 0 && currentIndex >= 0 ? Math.max(0, pickupIndex - currentIndex) : 0;
  const stopsToDestination = currentIndex >= 0 ? Math.max(0, withCoords.length - currentIndex - 1) : Math.max(0, withCoords.length - 1);
  // The stretches still ahead, so the ratio learned on this route at this hour
  // and day type can be read for exactly those stretches.
  const legsBetween = (from: number, to: number) => {
    const legs: { fromStationId: string; toStationId: string }[] = [];
    for (let i = Math.max(0, from); i < to; i++) {
      const a = withCoords[i];
      const b = withCoords[i + 1];
      if (a && b) legs.push({ fromStationId: a.id, toStationId: b.id });
    }
    return legs;
  };
  const learnedToPickup = pickupIndex > currentIndex ? await historyFactor(legsBetween(currentIndex, pickupIndex)) : null;
  const learnedToDestination = withCoords.length > 1
    ? await historyFactor(legsBetween(currentIndex, withCoords.length - 1))
    : null;
  // Learned history first, then how this trip is running right now, then the
  // road graph's own duration untouched. A thin history is reported but not
  // trusted: it takes HISTORY_MIN_SAMPLES observations to move the number.
  const trustedPickup = learnedToPickup && learnedToPickup.samples >= HISTORY_MIN_SAMPLES ? learnedToPickup : null;
  const trustedDestination = learnedToDestination && learnedToDestination.samples >= HISTORY_MIN_SAMPLES ? learnedToDestination : null;
  const pickupFactor = trustedPickup ? clampFactor(trustedPickup.factor) : liveFactor;
  const destinationFactor = trustedDestination ? clampFactor(trustedDestination.factor) : liveFactor;
  const factorSource = trustedPickup || trustedDestination ? 'history' : liveFactor === 1 ? 'none' : 'live';
  // Speed first (his own GPS), then the road graph corrected by that factor.
  const travelToPickup = !stale && speed && alongToPickup !== null
    ? (alongToPickup / speed.kmh) * 60
    : toPickup
      ? toPickup.durationMinutes * pickupFactor
      : null;
  const travelToDestination = !stale && speed && alongToDestination !== null
    ? (alongToDestination / speed.kmh) * 60
    : toDestination
      ? toDestination.durationMinutes * destinationFactor
      : null;
  const etaToPickup = stale || travelToPickup === null ? null : withFloor(travelToPickup + (Math.max(0, stopsBeforePickup) * DWELL_SECONDS) / 60);
  const etaToDestination = stale || travelToDestination === null ? null : withFloor(travelToDestination + (Math.max(0, stopsToDestination) * DWELL_SECONDS) / 60);
  const currentStation = currentIndex >= 0 ? stations[currentIndex] : null;
  // What this passenger already said about the ride, so the end-of-ride screen
  // can open on his own rating instead of looking unrated after he sent one.
  const myRating = await one<any>(
    `select stars, comment from wasalni.trip_ratings where trip_id = $1 and passenger_id = $2`,
    [trip.id, passengerId],
  );
  return {
    trip_id: trip.id,
    my_rating: myRating ? { stars: Number(myRating.stars), comment: myRating.comment ?? null } : null,
    status: trip.status,
    route: trip.route,
    bus: trip.vehicle,
    driver: trip.driver,
    location: trip.location,
    pickup,
    distance_km: distance,
    eta_minutes: etaToPickup,
    current_station: currentStation ? { id: currentStation.id, name: currentStation.name } : null,
    stops_remaining: currentIndex >= 0 ? Math.max(0, stations.length - currentIndex - 1) : null,
    stations_total: stations.length,
    route_shape: routeShape,
    stations: stations.map((s) => ({
      id: s.id,
      name: s.name,
      lat: s.lat === null ? null : Number(s.lat),
      lng: s.lng === null ? null : Number(s.lng),
      sequence: Number(s.sequence),
      passed: currentIndex >= 0 && Number(s.sequence) <= Number(stations[currentIndex]?.sequence ?? 0),
    })),
    eta_to_pickup_minutes: etaToPickup,
    eta_to_destination_minutes: etaToDestination,
    eta_detail: {
      source: toPickup || toDestination ? 'osrm' : 'unavailable',
      road_distance_to_pickup_km: toPickup ? Number(toPickup.distanceKm.toFixed(2)) : null,
      routing_minutes_to_pickup: toPickup ? Number(toPickup.durationMinutes.toFixed(1)) : null,
      road_distance_to_destination_km: toDestination ? Number(toDestination.distanceKm.toFixed(2)) : null,
      routing_minutes_to_destination: toDestination ? Number(toDestination.durationMinutes.toFixed(1)) : null,
      dwell_seconds_per_stop: DWELL_SECONDS,
      stops_before_pickup: stopsBeforePickup,
      stops_to_destination: stopsToDestination,
      correction_factor: Number(pickupFactor.toFixed(2)),
      correction_factor_to_destination: Number(destinationFactor.toFixed(2)),
      live_correction_factor: Number(liveFactor.toFixed(2)),
      history_factor: learnedToPickup ? Number(learnedToPickup.factor.toFixed(2)) : null,
      history_samples: learnedToPickup ? learnedToPickup.samples : 0,
      history_factor_to_destination: learnedToDestination ? Number(learnedToDestination.factor.toFixed(2)) : null,
      history_samples_to_destination: learnedToDestination ? learnedToDestination.samples : 0,
      history_min_samples: HISTORY_MIN_SAMPLES,
      factor_source: factorSource,
      location_stale: stale,
      gps_speed_kmh: speed ? Number(speed.kmh.toFixed(1)) : null,
      gps_speed_samples: speed ? speed.samples : 0,
      distance_along_route_to_pickup_km: alongToPickup === null ? null : Number(alongToPickup.toFixed(2)),
      distance_along_route_to_destination_km: alongToDestination === null ? null : Number(alongToDestination.toFixed(2)),
      method: stale ? 'unknown_stale_location' : speed && alongToPickup !== null ? 'gps_speed' : toPickup ? 'routing' : 'unavailable',
      driven_expected_minutes: drivenExpected === null ? null : Number(drivenExpected.toFixed(1)),
      driven_actual_minutes: drivenActual === null ? null : Number(drivenActual.toFixed(1)),
    },
    fare: myRequest?.fare ?? null,
    seats_available: trip.seats_available,
    my_request: myRequest,
    updated_at: new Date().toISOString(),
  };
}

route({
  method: 'get',
  path: '/api/passenger/trips/:id/track',
  tag: 'Passenger',
  summary: 'Live tracking: bus position, distance and ETA to my pickup',
  auth: 'passenger',
  params: z.object({ id: z.string().uuid() }),
  handler: async ({ user, params }) => trackingPayload(params.id, user!.id),
});

route({
  method: 'get',
  path: '/api/passenger/trips/:id/live',
  tag: 'Passenger',
  summary: 'The same tracking payload as a stream (server-sent events, every 2s)',
  description:
    'One connection per open tracker instead of a request every few seconds: the server pushes the tracking payload every two seconds and stops when the app disconnects. Same body as GET /passenger/trips/{id}/track.',
  auth: 'passenger',
  params: z.object({ id: z.string().uuid() }),
  handler: async ({ user, params, res }) => {
    res.setHeader('content-type', 'text/event-stream; charset=utf-8');
    res.setHeader('cache-control', 'no-cache, no-transform');
    res.setHeader('connection', 'keep-alive');
    res.flushHeaders?.();
    let closed = false;
    let sending = false;
    const push = async () => {
      if (closed || sending) return;
      sending = true;
      try {
        const payload = await trackingPayload(params.id, user!.id);
        res.write(`event: track\ndata: ${JSON.stringify(payload)}\n\n`);
      } catch (error) {
        res.write(`event: error\ndata: ${JSON.stringify({ message: (error as Error).message })}\n\n`);
      } finally {
        sending = false;
      }
    };
    await push();
    const timer = setInterval(push, 2000);
    const stop = () => {
      closed = true;
      clearInterval(timer);
    };
    res.on('close', stop);
    res.on('finish', stop);
    return undefined;
  },
});

route({
  method: 'post',
  path: '/api/passenger/requests',
  tag: 'Passenger',
  summary: 'Request a ride (45-second window for a driver to accept)',
  description:
    'Give a trip or a pickup station. The API prices the ride, sets the accept window from RIDE_REQUEST_TTL_SECONDS and notifies the drivers who are online. While a request is pending or accepted the passenger cannot open another.',
  auth: 'passenger',
  body: z.object({
    trip_id: z.string().uuid().optional(),
    pickup_station_id: z.string().uuid().optional(),
    dropoff_station_id: z.string().uuid().optional(),
    passengers_count: z.number().int().min(1).max(6).default(1),
    note: z.string().trim().max(300).optional(),
  }),
  handler: async ({ user, body }) => {
    await expireStaleRequests();
    const open = await one(
      `select 1 from wasalni.ride_requests where passenger_id = $1 and status in ('pending','accepted')`,
      [user!.id],
    );
    if (open) throw conflict('عندك طلب رحلة مفتوح بالفعل', 'request_already_open');

    let trip: any = null;
    if (body.trip_id) {
      trip = await one<any>(`select * from wasalni.trips where id = $1`, [body.trip_id]);
      if (!trip) throw notFound('الرحلة غير موجودة');
      if (trip.status !== 'active') throw badRequest('الرحلة مش شغالة دلوقتي');
      if (Number(trip.seats_taken) + body.passengers_count > Number(trip.seats_total)) {
        throw conflict('مفيش مقاعد كفاية في الرحلة دي', 'no_seats');
      }
    }

    let pickupStation: any = null;
    if (body.pickup_station_id) {
      pickupStation = await one<any>(`select * from wasalni.stations where id = $1`, [body.pickup_station_id]);
      if (!pickupStation) throw notFound('المحطة غير موجودة');
      if (trip && pickupStation.route_id !== trip.route_id) throw badRequest('المحطة مش على خط الرحلة');
    } else if (!trip) {
      throw badRequest('حدد رحلة أو محطة للانطلاق');
    }

    const dropStation = body.dropoff_station_id
      ? await one<any>(`select * from wasalni.stations where id = $1`, [body.dropoff_station_id])
      : null;

    let distanceKm = 1.5;
    if (pickupStation?.lat !== null && pickupStation?.lat !== undefined && dropStation?.lat !== null && dropStation?.lat !== undefined) {
      distanceKm = haversineKm(
        { lat: Number(pickupStation.lat), lng: Number(pickupStation.lng) },
        { lat: Number(dropStation.lat), lng: Number(dropStation.lng) },
      );
    }
    const fare = fareFor(distanceKm, body.passengers_count);
    const expiresAt = new Date(Date.now() + rideRequestTtl() * 1000);

    const request = await one<any>(
      `insert into wasalni.ride_requests
         (passenger_id, trip_id, pickup_station_id, dropoff_station_id, pickup_label, dropoff_label,
          passengers_count, fare, distance_km, eta_minutes, status, expires_at)
       values ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,'pending',$11)
       returning id`,
      [
        user!.id,
        body.trip_id ?? null,
        body.pickup_station_id ?? null,
        body.dropoff_station_id ?? null,
        pickupStation?.name ?? (trip ? 'محطة على الخط' : 'موقع الراكب'),
        dropStation?.name ?? null,
        body.passengers_count,
        fare,
        distanceKm,
        estimateEtaMinutes(distanceKm),
        expiresAt.toISOString(),
      ],
    );

    // Tell the drivers who are online; each one gets the card the driver app shows.
    const drivers = await q<{ user_id: string }>(
      `select dp.user_id from wasalni.driver_profiles dp
         join wasalni.driver_applications a on a.driver_id = dp.user_id
        where dp.is_online and a.status = 'approved'`,
    );
    for (const d of drivers) {
      await notify(d.user_id, {
        type: 'ride_request',
        title: 'طلب رحلة جديد',
        body: `${user!.full_name ?? 'راكب'} من ${pickupStation?.name ?? 'نقطة قريبة'} - ${body.passengers_count} راكب`,
        data: { ride_request_id: request!.id },
      });
    }

    return { request: await loadRideRequest(request!.id), expires_in_seconds: rideRequestTtl(), notified_drivers: drivers.length };
  },
});

route({
  method: 'get',
  path: '/api/passenger/requests',
  tag: 'Passenger',
  summary: 'My ride requests',
  auth: 'passenger',
  query: z.object({ status: z.string().optional(), page: z.string().optional(), limit: z.string().optional() }),
  handler: async ({ user, query }) => {
    await expireStaleRequests();
    const { page, limit, offset } = pagination(query);
    const params: unknown[] = [user!.id];
    let where = `where r.passenger_id = $1`;
    if (query.status) {
      params.push(query.status);
      where += ` and r.status = $${params.length}`;
    }
    const rows = await listRideRequests(where, params, 'r.created_at desc', limit + offset);
    const total = await one<{ count: string }>(
      `select count(*)::text as count from wasalni.ride_requests r ${where}`,
      params,
    );
    return list(rows.slice(offset), Number(total?.count ?? 0), page, limit);
  },
});

route({
  method: 'get',
  path: '/api/passenger/requests/:id',
  tag: 'Passenger',
  summary: 'One of my ride requests',
  auth: 'passenger',
  params: z.object({ id: z.string().uuid() }),
  handler: async ({ user, params }) => {
    const row = await one<any>(`select passenger_id from wasalni.ride_requests where id = $1`, [params.id]);
    if (!row) throw notFound('الطلب غير موجود');
    if (row.passenger_id !== user!.id) throw forbidden('الطلب ده مش بتاعك');
    return { request: await loadRideRequest(params.id) };
  },
});

route({
  method: 'post',
  path: '/api/passenger/requests/:id/cancel',
  tag: 'Passenger',
  summary: 'Cancel my pending or accepted request',
  auth: 'passenger',
  params: z.object({ id: z.string().uuid() }),
  handler: async ({ user, params }) => {
    const row = await one<any>(`select * from wasalni.ride_requests where id = $1`, [params.id]);
    if (!row) throw notFound('الطلب غير موجود');
    if (row.passenger_id !== user!.id) throw forbidden('الطلب ده مش بتاعك');
    if (!['pending', 'accepted'].includes(row.status)) throw badRequest('مش ممكن تلغي طلب في الحالة دي');
    await tx(async (c) => {
      await c.query(`update wasalni.ride_requests set status = 'cancelled', responded_at = now() where id = $1`, [params.id]);
      if (row.trip_id) {
        await c.query(`update wasalni.trips set seats_taken = greatest(0, seats_taken - $2) where id = $1`, [row.trip_id, row.passengers_count]);
      }
    });
    if (row.driver_id) {
      await notify(row.driver_id, {
        type: 'ride_request_cancelled',
        title: 'الراكب ألغى الرحلة',
        body: 'الطلب اتلغى، المقاعد رجعت للرحلة.',
        data: { ride_request_id: row.id },
      });
    }
    return { request: await loadRideRequest(params.id) };
  },
});

route({
  method: 'post',
  path: '/api/passenger/trips/:id/rating',
  tag: 'Passenger',
  summary: 'Rate the driver after a ride',
  auth: 'passenger',
  params: z.object({ id: z.string().uuid() }),
  body: z.object({
    stars: z.number().int().min(1).max(5),
    comment: z.string().trim().max(500).optional(),
  }),
  handler: async ({ user, params, body }) => {
    const trip = await loadTrip(params.id);
    if (!trip) throw notFound('الرحلة غير موجودة');
    const mine = await one<any>(
      `select id from wasalni.ride_requests
        where trip_id = $1 and passenger_id = $2 and status = 'completed'
        order by created_at desc limit 1`,
      [params.id, user!.id],
    );
    if (!mine) throw badRequest('ما ينفعش تقيّم رحلة مش بتاعتك أو لسه مخلصتش', 'not_your_ride');
    const row = await one<any>(
      `insert into wasalni.trip_ratings (trip_id, passenger_id, driver_id, stars, comment)
       values ($1,$2,$3,$4,$5)
       on conflict (trip_id, passenger_id) do update
         set stars = excluded.stars,
             -- A second rating that sends only stars keeps the note he wrote,
             -- instead of wiping it.
             comment = coalesce(excluded.comment, wasalni.trip_ratings.comment)
       returning id, stars, comment, created_at`,
      [params.id, user!.id, trip.driver.id, body.stars, body.comment ?? null],
    );
    // The driver's average is what his profile shows.
    await q(
      `update wasalni.driver_profiles set rating = (
         select round(avg(stars)::numeric, 1) from wasalni.trip_ratings where driver_id = $1
       ) where user_id = $1`,
      [trip.driver.id],
    );
    return {
      id: row!.id,
      stars: Number(row!.stars),
      comment: row!.comment ?? null,
      created_at: row!.created_at,
    };
  },
});

route({
  method: 'get',
  path: '/api/passenger/history',
  tag: 'Passenger',
  summary: 'My past rides',
  auth: 'passenger',
  query: z.object({ page: z.string().optional(), limit: z.string().optional() }),
  handler: async ({ user, query }) => {
    const { page, limit, offset } = pagination(query);
    const rows = await listRideRequests(
      `where r.passenger_id = $1 and r.status in ('completed','cancelled','declined','expired')`,
      [user!.id],
      'r.created_at desc',
      limit + offset,
    );
    const total = await one<{ count: string }>(
      `select count(*)::text as count from wasalni.ride_requests where passenger_id = $1 and status in ('completed','cancelled','declined','expired')`,
      [user!.id],
    );
    return list(rows.slice(offset), Number(total?.count ?? 0), page, limit);
  },
});

/// The line the bus drives, built from the stations this trip will actually
/// stop at, in their order. Cached per station sequence, so adding, skipping or
/// reordering a station produces its own line instead of a stale route shape.
async function shapeForStations(stations: any[]): Promise<number[][] | null> {
  const usable = stations.filter((s) => s.lat !== null && s.lng !== null);
  if (usable.length < 2) return null;
  const key = usable.map((s) => s.id).join(',');
  const cached = await one<any>(`select shape from wasalni.route_shapes where station_ids = $1`, [key]);
  if (Array.isArray(cached?.shape) && cached!.shape.length > 1) return cached!.shape;
  const path = usable.map((s) => `${Number(s.lng)},${Number(s.lat)}`).join(';');
  const url = `https://router.project-osrm.org/route/v1/driving/${path}?overview=full&geometries=geojson&steps=false`;
  try {
    const response = await fetch(url, { signal: AbortSignal.timeout(8000) });
    const body: any = await response.json();
    const coordinates = body?.routes?.[0]?.geometry?.coordinates;
    if (body?.code !== 'Ok' || !Array.isArray(coordinates)) return null;
    const shape = coordinates.map(([lng, lat]: [number, number]) => [Number(lat.toFixed(6)), Number(lng.toFixed(6))]);
    await q(
      `insert into wasalni.route_shapes (station_ids, shape) values ($1, $2::jsonb)
       on conflict (station_ids) do update set shape = excluded.shape, updated_at = now()`,
      [key, JSON.stringify(shape)],
    );
    return shape;
  } catch {
    return null;
  }
}

/* ---------------- ETA ---------------- */

const DWELL_SECONDS = Number(process.env.ETA_DWELL_SECONDS ?? 25);
const CORRECTION_MIN = 0.6;
const CORRECTION_MAX = 2.0;

type RoadLeg = { distanceKm: number; durationMinutes: number };

async function roadLeg(points: { lat: number; lng: number }[]): Promise<RoadLeg | null> {
  if (points.length < 2) return null;
  const path = points.map((p) => `${p.lng},${p.lat}`).join(';');
  const url = `https://router.project-osrm.org/route/v1/driving/${path}?overview=false&steps=false`;
  try {
    const response = await fetch(url, { signal: AbortSignal.timeout(6000) });
    const body: any = await response.json();
    if (body?.code !== 'Ok' || !body.routes?.length) return null;
    return { distanceKm: body.routes[0].distance / 1000, durationMinutes: body.routes[0].duration / 60 };
  } catch {
    return null;
  }
}

/// A learned ratio is held inside the same band as the live one, so a single
/// strange observation cannot throw the ETA off the road.
function clampFactor(raw: number): number {
  if (!Number.isFinite(raw) || raw <= 0) return 1;
  return Math.min(CORRECTION_MAX, Math.max(CORRECTION_MIN, raw));
}

function trafficFactor(expectedMinutes: number | null | undefined, actualMinutes: number | null | undefined): number {
  if (!expectedMinutes || expectedMinutes < 0.5 || actualMinutes === null || actualMinutes === undefined) return 1;
  const raw = actualMinutes / expectedMinutes;
  return Math.min(CORRECTION_MAX, Math.max(CORRECTION_MIN, raw));
}

function withFloor(minutes: number | null): number | null {
  if (minutes === null) return null;
  return Math.max(1, Math.round(minutes));
}

function etaMinutes(leg: RoadLeg | null, stopsBefore: number, factor: number): number | null {
  if (!leg) return null;
  const dwell = (Math.max(0, stopsBefore) * DWELL_SECONDS) / 60;
  return withFloor(leg.durationMinutes * factor + dwell);
}

/* ---------------- speed from the driver's own fixes ---------------- */

const SPEED_WINDOW_SECONDS = 120;
const SPEED_MIN_SAMPLES = 2;
const SPEED_MIN_KMH = 3;
const SPEED_MAX_KMH = 90;
const STALE_LOCATION_SECONDS = 90;
/// How many observations of a stretch it takes before the learned ratio is
/// trusted over this trip's own correction.
const HISTORY_MIN_SAMPLES = 3;

async function gpsSpeedKmh(driverId: string): Promise<{ kmh: number; samples: number } | null> {
  const fixes = await q<any>(
    `select lat, lng, recorded_at from wasalni.driver_locations
      where driver_id = $1 and recorded_at > now() - interval '${SPEED_WINDOW_SECONDS} seconds'
      order by recorded_at desc limit 8`,
    [driverId],
  );
  if (fixes.length < SPEED_MIN_SAMPLES) return null;
  const newest = fixes[0];
  const oldest = fixes[fixes.length - 1];
  const seconds = (new Date(newest.recorded_at).getTime() - new Date(oldest.recorded_at).getTime()) / 1000;
  if (seconds < 5) return null;
  let meters = 0;
  for (let i = 1; i < fixes.length; i++) {
    meters += haversineKm(
      { lat: Number(fixes[i].lat), lng: Number(fixes[i].lng) },
      { lat: Number(fixes[i - 1].lat), lng: Number(fixes[i - 1].lng) },
    ) * 1000;
  }
  const kmh = (meters / seconds) * 3.6;
  if (kmh < SPEED_MIN_KMH || kmh > SPEED_MAX_KMH) return null;
  return { kmh, samples: fixes.length };
}

function distanceAlongShape(
  shape: number[][],
  bus: { lat: number; lng: number },
  target: { lat: number; lng: number },
): number | null {
  if (shape.length < 2) return null;
  const nearest = (point: { lat: number; lng: number }) => {
    let best = 0;
    let bestKm = Infinity;
    shape.forEach(([lat, lng], index) => {
      const km = haversineKm(point, { lat, lng });
      if (km < bestKm) { bestKm = km; best = index; }
    });
    return best;
  };
  const from = nearest(bus);
  const to = nearest(target);
  if (to <= from) return null;
  let km = 0;
  for (let i = from + 1; i <= to; i++) {
    km += haversineKm({ lat: shape[i - 1][0], lng: shape[i - 1][1] }, { lat: shape[i][0], lng: shape[i][1] });
  }
  return km;
}
