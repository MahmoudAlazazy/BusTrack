import { z } from 'zod';
import { route } from '../http';
import { one, q, tx } from '../db';
import { badRequest, conflict, forbidden, notFound } from '../util';
import { list, pagination } from '../util';
import {
  expireStaleRequests,
  haversineKm,
  recordSegment,
  roadMinutes,
  listRideRequests,
  listTrips,
  loadRideRequest,
  loadTrip,
  notify,
} from '../domain';

async function myApplication(driverId: string) {
  return one<any>(`select * from wasalni.driver_applications where driver_id = $1`, [driverId]);
}

async function activeTripOf(driverId: string) {
  const rows = await listTrips(`where t.driver_id = $1 and t.status = 'active'`, [driverId], 't.started_at desc', 1);
  return rows[0] ?? null;
}

function applicationDto(row: any) {
  if (!row) return null;
  return {
    id: row.id,
    status: row.status,
    national_id_front_url: row.national_id_front_url,
    national_id_back_url: row.national_id_back_url,
    license_front_url: row.license_front_url,
    license_back_url: row.license_back_url,
    photo_url: row.photo_url,
    rejection_reason: row.rejection_reason,
    submitted_at: row.submitted_at ? new Date(row.submitted_at).toISOString() : null,
    reviewed_at: row.reviewed_at ? new Date(row.reviewed_at).toISOString() : null,
    documents_complete: Boolean(row.national_id_front_url && row.national_id_back_url && row.license_front_url && row.license_back_url && row.photo_url),
  };
}

/// How close the bus has to come to a station for it to count as reached.
const STATION_RADIUS_KM = 0.3;

/// Records the station the bus has reached, from its own position: the furthest
/// station ahead of the one already recorded that the bus is now within
/// [STATION_RADIUS_KM] of. It only ever moves forward, so GPS jitter near a
/// station it already passed cannot send it back.
async function advanceStation(
  tripId: string,
  lat: number,
  lng: number,
): Promise<{ id: string; name: string; stops_remaining: number } | null> {
  const trip = await one<any>(`select id, route_id, current_station_id, started_at from wasalni.trips where id = $1`, [tripId]);
  if (!trip) return null;
  const stations = await q<any>(
    `select id, name, sequence, lat, lng from wasalni.stations
      where route_id = $1 and lat is not null and lng is not null
      order by sequence`,
    [trip.route_id],
  );
  if (!stations.length) return null;
  const currentIndex = stations.findIndex((s) => s.id === trip.current_station_id);
  let reachedIndex = currentIndex;
  stations.forEach((station, index) => {
    if (index <= currentIndex) return;
    const km = haversineKm({ lat, lng }, { lat: Number(station.lat), lng: Number(station.lng) });
    if (km <= STATION_RADIUS_KM) reachedIndex = index;
  });
  if (reachedIndex === currentIndex) return null;
  const reached = stations[reachedIndex];
  await q(`update wasalni.trips set current_station_id = $2 where id = $1`, [tripId, reached.id]);

  // What the road graph expected for the stretch just driven, against what it
  // actually took: the observation the ETA learns from.
  const previous = currentIndex >= 0 ? stations[currentIndex] : null;
  const lastSeen = await one<any>(
    `select created_at from wasalni.segment_observations where trip_id = $1 order by created_at desc limit 1`,
    [tripId],
  );
  const since = lastSeen?.created_at ? new Date(lastSeen.created_at) : trip.started_at ? new Date(trip.started_at) : null;
  if (previous && since) {
    const expected = await roadMinutes(
      { lat: Number(previous.lat), lng: Number(previous.lng) },
      { lat: Number(reached.lat), lng: Number(reached.lng) },
    );
    const actual = (Date.now() - since.getTime()) / 60000;
    if (expected && actual > 0) {
      await recordSegment({
        routeId: trip.route_id,
        tripId,
        fromStationId: previous.id,
        toStationId: reached.id,
        expectedMinutes: expected,
        actualMinutes: actual,
      });
    }
  }
  return {
    id: reached.id,
    name: reached.name,
    stops_remaining: Math.max(0, stations.length - reachedIndex - 1),
  };
}

route({
  method: 'patch',
  path: '/api/driver/application/documents',
  tag: 'Driver',
  summary: 'Replace one or more of my document images',
  description:
    'Updates only the documents sent and leaves the application where it stands: an approved driver who renews a licence does not fall back into the review queue. Upload the files first through POST /api/uploads.',
  auth: 'driver',
  body: z.object({
    national_id_front_url: z.string().trim().url().optional(),
    national_id_back_url: z.string().trim().url().optional(),
    license_front_url: z.string().trim().url().optional(),
    license_back_url: z.string().trim().url().optional(),
    photo_url: z.string().trim().url().optional(),
  }),
  handler: async ({ user, body }) => {
    const existing = await myApplication(user!.id);
    if (!existing) throw notFound('مفيش ملف سائق');
    const fields = ['national_id_front_url', 'national_id_back_url', 'license_front_url', 'license_back_url', 'photo_url'] as const;
    const provided = fields.filter((field) => (body as any)[field]);
    if (!provided.length) throw badRequest('مفيش مستندات في الطلب');
    const row = await one<any>(
      `update wasalni.driver_applications set
         ${provided.map((field, index) => `${field} = $${index + 2}`).join(', ')}, updated_at = now()
       where driver_id = $1 returning *`,
      [user!.id, ...provided.map((field) => (body as any)[field])],
    );
    if (row?.photo_url) {
      await q(`update wasalni.users set avatar_url = $2, updated_at = now() where id = $1`, [user!.id, row.photo_url]);
    }
    return { application: applicationDto(row) };
  },
});

route({
  method: 'get',
  path: '/api/driver/application',
  tag: 'Driver',
  summary: 'My driver application and its review state',
  auth: 'driver',
  handler: async ({ user }) => ({ application: applicationDto(await myApplication(user!.id)) }),
});

route({
  method: 'post',
  path: '/api/driver/application',
  tag: 'Driver',
  summary: 'Submit or resubmit my documents (national ID, licence, photo)',
  description: 'Upload the files first through POST /api/uploads, then send their URLs here. A resubmission puts the application back in the pending queue for the fleet operator.',
  auth: 'driver',
  body: z.object({
    national_id_front_url: z.string().trim().url(),
    national_id_back_url: z.string().trim().url(),
    license_front_url: z.string().trim().url(),
    license_back_url: z.string().trim().url(),
    photo_url: z.string().trim().url(),
  }),
  handler: async ({ user, body }) => {
    const existing = await myApplication(user!.id);
    if (existing?.status === 'approved') throw conflict('حسابك معتمد بالفعل', 'already_approved');
    const row = await one<any>(
      `update wasalni.driver_applications set
         national_id_front_url = $2, national_id_back_url = $3, license_front_url = $4,
         license_back_url = $5, photo_url = $6, status = 'pending', rejection_reason = null,
         submitted_at = now(), reviewed_at = null, reviewed_by = null
       where driver_id = $1 returning *`,
      [user!.id, body.national_id_front_url, body.national_id_back_url, body.license_front_url, body.license_back_url, body.photo_url],
    );
    if (!row) throw notFound('ملف السائق غير موجود');
    await q(`update wasalni.users set avatar_url = coalesce(avatar_url, $2), updated_at = now() where id = $1`, [user!.id, body.photo_url]);
    const admins = await q<{ id: string }>(`select id from wasalni.users where role = 'admin' and status = 'active'`);
    for (const admin of admins) {
      await notify(admin.id, {
        type: 'driver_application',
        title: 'طلب انضمام سائق',
        body: `${user!.full_name ?? 'سائق'} رفع مستنداته ومحتاج مراجعة.`,
        data: { driver_id: user!.id, application_id: row.id },
      });
    }
    return { application: applicationDto(row) };
  },
});

route({
  method: 'get',
  path: '/api/driver/home',
  tag: 'Driver',
  summary: 'Driver home: online state, current trip, incoming requests, today’s numbers',
  auth: 'driver-approved',
  handler: async ({ user }) => {
    await expireStaleRequests();
    const profile = await one<any>(`select * from wasalni.driver_profiles where user_id = $1`, [user!.id]);
    const trip = await activeTripOf(user!.id);
    const requests = await listRideRequests(`where r.status = 'pending' and r.expires_at > now()`, [], 'r.created_at desc', 20);
    const today = await one<any>(
      `select count(*)::int as trips,
              coalesce(sum((select count(*) from wasalni.ride_requests rr where rr.trip_id = t.id and rr.status = 'completed')),0)::int as passengers
         from wasalni.trips t
        where t.driver_id = $1 and t.started_at >= date_trunc('day', now())`,
      [user!.id],
    );
    const unread = await one<{ count: string }>(`select count(*)::text as count from wasalni.notifications where user_id = $1 and read_at is null`, [user!.id]);
    return {
      is_online: profile?.is_online ?? false,
      location: profile?.current_lat === null || profile?.current_lat === undefined
        ? null
        : { lat: Number(profile.current_lat), lng: Number(profile.current_lng), heading: profile.heading === null ? null : Number(profile.heading), updated_at: profile.location_updated_at ? new Date(profile.location_updated_at).toISOString() : null },
      current_trip: trip,
      incoming_requests: requests,
      today: { trips: Number(today?.trips ?? 0), passengers: Number(today?.passengers ?? 0) },
      rating: profile?.rating === null || profile?.rating === undefined ? null : Number(profile.rating),
      total_trips: Number(profile?.total_trips ?? 0),
      unread_notifications: Number(unread?.count ?? 0),
    };
  },
});

route({
  method: 'patch',
  path: '/api/driver/status',
  tag: 'Driver',
  summary: 'Go online or offline',
  auth: 'driver-approved',
  body: z.object({ is_online: z.boolean() }),
  handler: async ({ user, body }) => {
    const row = await one<any>(
      `update wasalni.driver_profiles set is_online = $2, updated_at = now() where user_id = $1 returning is_online`,
      [user!.id, body.is_online],
    );
    if (!row) throw notFound('ملف السائق غير موجود');
    return { is_online: row.is_online };
  },
});

route({
  method: 'post',
  path: '/api/driver/location',
  tag: 'Driver',
  summary: 'Push the bus position (the passenger app and the dashboard read it)',
  auth: 'driver-approved',
  body: z.object({
    lat: z.number().min(-90).max(90),
    lng: z.number().min(-180).max(180),
    heading: z.number().min(0).max(360).optional(),
    speed_mps: z.number().min(0).max(60).optional(),
    trip_id: z.string().uuid().optional(),
  }),
  handler: async ({ user, body }) => {
    const trip = body.trip_id
      ? await one<any>(`select id from wasalni.trips where id = $1 and driver_id = $2`, [body.trip_id, user!.id])
      : await activeTripOf(user!.id);
    await tx(async (c) => {
      await c.query(
        `update wasalni.driver_profiles set current_lat = $2, current_lng = $3, heading = $4, speed_mps = $5,
                location_updated_at = now(), updated_at = now()
          where user_id = $1`,
        [user!.id, body.lat, body.lng, body.heading ?? null, body.speed_mps ?? null],
      );
      await c.query(
        `insert into wasalni.driver_locations (driver_id, trip_id, lat, lng, heading, speed_mps) values ($1,$2,$3,$4,$5,$6)`,
        [user!.id, trip?.id ?? null, body.lat, body.lng, body.heading ?? null, body.speed_mps ?? null],
      );
    });
    const station = trip ? await advanceStation(trip.id, body.lat, body.lng) : null;
    return {
      recorded: true,
      trip_id: trip?.id ?? null,
      current_station: station,
      at: new Date().toISOString(),
    };
  },
});

route({
  method: 'get',
  path: '/api/driver/requests',
  tag: 'Driver',
  summary: 'Incoming ride requests (the cards on the driver home)',
  auth: 'driver-approved',
  query: z.object({ status: z.enum(['pending', 'accepted', 'completed', 'declined', 'expired', 'cancelled']).default('pending') }),
  handler: async ({ user, query }) => {
    await expireStaleRequests();
    if (query.status === 'pending') {
      return { items: await listRideRequests(`where r.status = 'pending' and r.expires_at > now()`, [], 'r.created_at desc', 50) };
    }
    return { items: await listRideRequests(`where r.status = $1 and r.driver_id = $2`, [query.status, user!.id], 'r.created_at desc', 50) };
  },
});

route({
  method: 'get',
  path: '/api/driver/requests/:id',
  tag: 'Driver',
  summary: 'One request with the rider, route, distance and countdown',
  auth: 'driver-approved',
  params: z.object({ id: z.string().uuid() }),
  handler: async ({ params }) => {
    const request = await loadRideRequest(params.id);
    if (!request) throw notFound('الطلب غير موجود');
    return { request };
  },
});

route({
  method: 'post',
  path: '/api/driver/requests/:id/accept',
  tag: 'Driver',
  summary: 'Accept a request',
  description: 'Claims the request for this driver, attaches it to the driver’s active trip (starting one on the request’s route if there is none), takes the seats, opens a chat thread and notifies the passenger.',
  auth: 'driver-approved',
  params: z.object({ id: z.string().uuid() }),
  handler: async ({ user, params }) => {
    const result = await tx(async (c) => {
      const reqRes = await c.query(`select * from wasalni.ride_requests where id = $1 for update`, [params.id]);
      const request = reqRes.rows[0];
      if (!request) throw notFound('الطلب غير موجود');
      if (request.status !== 'pending') throw conflict('الطلب اتاخد أو انتهى', 'request_not_pending');
      if (new Date(request.expires_at).getTime() < Date.now()) throw conflict('انتهى وقت الطلب', 'request_expired');

      let tripId: string | null = request.trip_id;
      if (!tripId) {
        const active = await c.query(`select id from wasalni.trips where driver_id = $1 and status = 'active' order by started_at desc limit 1`, [user!.id]);
        if (active.rowCount) {
          tripId = active.rows[0].id;
        } else {
          const station = request.pickup_station_id
            ? (await c.query(`select route_id from wasalni.stations where id = $1`, [request.pickup_station_id])).rows[0]
            : null;
          if (!station) throw badRequest('مفيش خط مرتبط بالطلب، ابدأ رحلة الأول');
          const vehicle = (await c.query(`select id, capacity from wasalni.vehicles where driver_id = $1 and is_active order by created_at desc limit 1`, [user!.id])).rows[0];
          const created = await c.query(
            `insert into wasalni.trips (route_id, driver_id, vehicle_id, status, seats_total, started_at)
             values ($1,$2,$3,'active',$4, now()) returning id`,
            [station.route_id, user!.id, vehicle?.id ?? null, vehicle?.capacity ?? 14],
          );
          tripId = created.rows[0].id;
        }
      }

      const tripRes = await c.query(`select * from wasalni.trips where id = $1 for update`, [tripId]);
      const trip = tripRes.rows[0];
      if (Number(trip.seats_taken) + Number(request.passengers_count) > Number(trip.seats_total)) {
        throw conflict('مفيش مقاعد كفاية في الأتوبيس', 'no_seats');
      }
      await c.query(`update wasalni.trips set seats_taken = seats_taken + $2 where id = $1`, [tripId, request.passengers_count]);
      await c.query(
        `update wasalni.ride_requests set status = 'accepted', driver_id = $2, trip_id = $3, responded_at = now() where id = $1`,
        [params.id, user!.id, tripId],
      );
      await c.query(
        `insert into wasalni.chat_threads (driver_id, passenger_id, ride_request_id) values ($1,$2,$3)
         on conflict (driver_id, passenger_id) do update set ride_request_id = excluded.ride_request_id`,
        [user!.id, request.passenger_id, params.id],
      );
      return { tripId: tripId as string, passengerId: request.passenger_id as string };
    });

    await notify(result.passengerId, {
      type: 'ride_accepted',
      title: 'تم قبول الرحلة',
      body: `${user!.full_name ?? 'السائق'} في الطريق إليك.`,
      data: { ride_request_id: params.id, trip_id: result.tripId },
    });
    return { request: await loadRideRequest(params.id), trip: await loadTrip(result.tripId) };
  },
});

route({
  method: 'post',
  path: '/api/driver/requests/:id/decline',
  tag: 'Driver',
  summary: 'Decline a request',
  auth: 'driver-approved',
  params: z.object({ id: z.string().uuid() }),
  body: z.object({ reason: z.string().trim().max(200).optional() }),
  handler: async ({ user, params, body }) => {
    const request = await one<any>(`select * from wasalni.ride_requests where id = $1`, [params.id]);
    if (!request) throw notFound('الطلب غير موجود');
    if (request.status !== 'pending') throw conflict('الطلب اتاخد أو انتهى', 'request_not_pending');
    await q(
      `update wasalni.ride_requests set status = 'declined', driver_id = $2, responded_at = now() where id = $1`,
      [params.id, user!.id],
    );
    await notify(request.passenger_id, {
      type: 'ride_declined',
      title: 'السائق اعتذر عن الرحلة',
      body: body.reason || 'جرّب طلب تاني، فيه سواقين تانيين على الخط.',
      data: { ride_request_id: params.id },
    });
    return { request: await loadRideRequest(params.id) };
  },
});

route({
  method: 'get',
  path: '/api/driver/trips',
  tag: 'Driver',
  summary: 'My trips (current and past)',
  auth: 'driver-approved',
  query: z.object({ status: z.enum(['scheduled', 'active', 'completed', 'cancelled']).optional() }),
  handler: async ({ user, query }) => {
    if (query.status) {
      return { items: await listTrips(`where t.driver_id = $1 and t.status = $2`, [user!.id, query.status], 't.created_at desc', 50) };
    }
    return { items: await listTrips(`where t.driver_id = $1`, [user!.id], 't.created_at desc', 50) };
  },
});

route({
  method: 'post',
  path: '/api/driver/trips',
  tag: 'Driver',
  summary: 'Start a shift: open a trip on a route',
  auth: 'driver-approved',
  body: z.object({
    route_id: z.string().uuid(),
    vehicle_id: z.string().uuid().optional(),
    seats_total: z.number().int().min(1).max(80).optional(),
    scheduled_for: z.string().datetime().optional(),
  }),
  handler: async ({ user, body }) => {
    const open = await activeTripOf(user!.id);
    if (open) throw conflict('عندك رحلة شغالة بالفعل', 'trip_already_active');
    const route = await one(`select id from wasalni.bus_routes where id = $1 and is_active`, [body.route_id]);
    if (!route) throw notFound('الخط غير موجود أو غير مفعّل');
    const vehicle = body.vehicle_id
      ? await one<any>(`select * from wasalni.vehicles where id = $1 and driver_id = $2`, [body.vehicle_id, user!.id])
      : await one<any>(`select * from wasalni.vehicles where driver_id = $1 and is_active order by created_at desc limit 1`, [user!.id]);
    const row = await one<any>(
      `insert into wasalni.trips (route_id, driver_id, vehicle_id, status, seats_total, scheduled_for, started_at)
       values ($1,$2,$3,'active',$4,$5, now()) returning id`,
      [body.route_id, user!.id, vehicle?.id ?? null, body.seats_total ?? vehicle?.capacity ?? 14, body.scheduled_for ?? null],
    );
    await q(`update wasalni.driver_profiles set is_online = true, updated_at = now() where user_id = $1`, [user!.id]);
    return { trip: await loadTrip(row!.id) };
  },
});

route({
  method: 'post',
  path: '/api/driver/trips/:id/start',
  tag: 'Driver',
  summary: 'Start a scheduled trip',
  auth: 'driver-approved',
  params: z.object({ id: z.string().uuid() }),
  handler: async ({ user, params }) => {
    const row = await one<any>(`select * from wasalni.trips where id = $1 and driver_id = $2`, [params.id, user!.id]);
    if (!row) throw notFound('الرحلة غير موجودة');
    if (row.status === 'active') return { trip: await loadTrip(params.id) };
    if (row.status !== 'scheduled') throw badRequest('الرحلة مش قابلة للبدء');
    await q(`update wasalni.trips set status = 'active', started_at = now() where id = $1`, [params.id]);
    return { trip: await loadTrip(params.id) };
  },
});

route({
  method: 'post',
  path: '/api/driver/trips/:id/complete',
  tag: 'Driver',
  summary: 'End the trip: riders are marked completed and the driver’s counter goes up',
  auth: 'driver-approved',
  params: z.object({ id: z.string().uuid() }),
  handler: async ({ user, params }) => {
    const row = await one<any>(`select * from wasalni.trips where id = $1 and driver_id = $2`, [params.id, user!.id]);
    if (!row) throw notFound('الرحلة غير موجودة');
    if (row.status !== 'active') throw badRequest('الرحلة مش شغالة');
    const riders = await q<{ id: string; passenger_id: string }>(
      `update wasalni.ride_requests set status = 'completed' where trip_id = $1 and status = 'accepted' returning id, passenger_id`,
      [params.id],
    );
    await tx(async (c) => {
      await c.query(`update wasalni.trips set status = 'completed', ended_at = now() where id = $1`, [params.id]);
      await c.query(`update wasalni.driver_profiles set total_trips = total_trips + 1, updated_at = now() where user_id = $1`, [user!.id]);
    });
    for (const rider of riders) {
      await notify(rider.passenger_id, {
        type: 'ride_completed',
        title: 'وصلت بالسلامة',
        body: 'الرحلة خلصت. شكراً لاستخدامك وصلني.',
        data: { ride_request_id: rider.id, trip_id: params.id },
      });
    }
    return { trip: await loadTrip(params.id), completed_requests: riders.length };
  },
});

route({
  method: 'post',
  path: '/api/driver/trips/:id/cancel',
  tag: 'Driver',
  summary: 'Cancel the trip and release the riders',
  auth: 'driver-approved',
  params: z.object({ id: z.string().uuid() }),
  handler: async ({ user, params }) => {
    const row = await one<any>(`select * from wasalni.trips where id = $1 and driver_id = $2`, [params.id, user!.id]);
    if (!row) throw notFound('الرحلة غير موجودة');
    if (!['active', 'scheduled'].includes(row.status)) throw badRequest('الرحلة مش قابلة للإلغاء');
    const riders = await q<{ id: string; passenger_id: string }>(
      `update wasalni.ride_requests set status = 'cancelled' where trip_id = $1 and status in ('accepted','pending') returning id, passenger_id`,
      [params.id],
    );
    await q(`update wasalni.trips set status = 'cancelled', ended_at = now() where id = $1`, [params.id]);
    for (const rider of riders) {
      await notify(rider.passenger_id, {
        type: 'trip_cancelled',
        title: 'الرحلة اتلغت',
        body: 'السائق لغى الرحلة. جرّب خط تاني أو استنى الرحلة الجاية.',
        data: { ride_request_id: rider.id, trip_id: params.id },
      });
    }
    return { trip: await loadTrip(params.id), released_requests: riders.length };
  },
});

route({
  method: 'get',
  path: '/api/driver/trips/:id/passengers',
  tag: 'Driver',
  summary: 'Passenger manifest for the trip (who is on board)',
  auth: 'driver-approved',
  params: z.object({ id: z.string().uuid() }),
  handler: async ({ user, params }) => {
    const trip = await one(`select id from wasalni.trips where id = $1 and driver_id = $2`, [params.id, user!.id]);
    if (!trip) throw notFound('الرحلة غير موجودة');
    const items = await listRideRequests(`where r.trip_id = $1 and r.status in ('accepted','completed')`, [params.id], 'r.created_at asc', 100);
    return {
      items,
      onboard: items.filter((i) => i.boarded_at).length,
      total: items.length,
      seats: items.reduce((sum, i) => sum + i.passengers_count, 0),
    };
  },
});

route({
  method: 'post',
  path: '/api/driver/trips/:id/passengers/:requestId/board',
  tag: 'Driver',
  summary: 'Mark a passenger as boarded',
  auth: 'driver-approved',
  params: z.object({ id: z.string().uuid(), requestId: z.string().uuid() }),
  handler: async ({ user, params }) => {
    const trip = await one(`select id from wasalni.trips where id = $1 and driver_id = $2`, [params.id, user!.id]);
    if (!trip) throw notFound('الرحلة غير موجودة');
    const row = await one<any>(
      `update wasalni.ride_requests set boarded_at = now() where id = $1 and trip_id = $2 and status = 'accepted' returning id`,
      [params.requestId, params.id],
    );
    if (!row) throw notFound('الطلب غير موجود على الرحلة دي');
    return { request: await loadRideRequest(params.requestId) };
  },
});

route({
  method: 'get',
  path: '/api/driver/past-rides',
  tag: 'Driver',
  summary: 'Completed trips with their riders (the past rides screen)',
  auth: 'driver-approved',
  query: z.object({ page: z.string().optional(), limit: z.string().optional() }),
  handler: async ({ user, query }) => {
    const { page, limit, offset } = pagination(query);
    const trips = await listTrips(`where t.driver_id = $1 and t.status = 'completed'`, [user!.id], 't.ended_at desc', limit + offset);
    const total = await one<{ count: string }>(`select count(*)::text as count from wasalni.trips where driver_id = $1 and status = 'completed'`, [user!.id]);
    const pageItems = trips.slice(offset);
    const items = [];
    for (const trip of pageItems) {
      const riders = await listRideRequests(`where r.trip_id = $1 and r.status = 'completed'`, [trip.id], 'r.created_at asc', 100);
      items.push({ ...trip, riders });
    }
    return list(items, Number(total?.count ?? 0), page, limit);
  },
});

route({
  method: 'get',
  path: '/api/driver/vehicles',
  tag: 'Driver',
  summary: 'My buses',
  auth: 'driver-approved',
  handler: async ({ user }) => {
    const rows = await q<any>(`select * from wasalni.vehicles where driver_id = $1 order by created_at desc`, [user!.id]);
    return {
      items: rows.map((v) => ({ id: v.id, plate_number: v.plate_number, model: v.model, color: v.color, capacity: Number(v.capacity), is_active: v.is_active })),
    };
  },
});

route({
  method: 'post',
  path: '/api/driver/vehicles',
  tag: 'Driver',
  summary: 'Add a bus to my account',
  auth: 'driver-approved',
  body: z.object({
    plate_number: z.string().trim().min(3).max(20),
    model: z.string().trim().max(60).optional(),
    color: z.string().trim().max(30).optional(),
    capacity: z.number().int().min(1).max(80).default(14),
  }),
  handler: async ({ user, body }) => {
    const exists = await one(`select 1 from wasalni.vehicles where lower(plate_number) = lower($1)`, [body.plate_number]);
    if (exists) throw conflict('اللوحة مسجلة بالفعل', 'plate_taken');
    const row = await one<any>(
      `insert into wasalni.vehicles (driver_id, plate_number, model, color, capacity) values ($1,$2,$3,$4,$5) returning *`,
      [user!.id, body.plate_number, body.model ?? null, body.color ?? null, body.capacity],
    );
    await q(`update wasalni.driver_profiles set vehicle_id = coalesce(vehicle_id, $2) where user_id = $1`, [user!.id, row!.id]);
    return { vehicle: { id: row!.id, plate_number: row!.plate_number, model: row!.model, color: row!.color, capacity: Number(row!.capacity) } };
  },
});
