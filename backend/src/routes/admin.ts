import { z } from 'zod';
import { route } from '../http';
import { one, q, tx } from '../db';
import { ApiError, badRequest, conflict, notFound } from '../util';
import { list, pagination } from '../util';
import { listRideRequests, listTrips, loadRideRequest, loadTrip, notify } from '../domain';

route({
  method: 'get',
  path: '/api/admin/overview',
  tag: 'Admin',
  summary: 'Fleet command centre numbers',
  auth: 'admin',
  handler: async () => {
    const counts = await one<any>(`
      select
        (select count(*) from wasalni.vehicles where is_active)::int as buses,
        (select count(*) from wasalni.trips where status = 'active')::int as active_trips,
        (select count(*) from wasalni.driver_profiles where is_online)::int as online_drivers,
        (select count(*) from wasalni.users where role = 'driver' and status = 'active')::int as drivers,
        (select count(*) from wasalni.driver_applications where status = 'pending')::int as pending_applications,
        (select count(*) from wasalni.users where role = 'passenger' and status = 'active')::int as passengers,
        (select count(*) from wasalni.ride_requests where created_at >= date_trunc('day', now()))::int as requests_today,
        (select coalesce(sum(passengers_count),0) from wasalni.ride_requests where status in ('accepted','completed') and created_at >= date_trunc('day', now()))::int as riders_today,
        (select count(*) from wasalni.ride_requests where status = 'pending' and expires_at > now())::int as open_requests,
        (select count(*) from wasalni.bus_routes where is_active)::int as routes
    `);
    const activeTrips = await listTrips(`where t.status = 'active'`, [], 't.started_at desc', 10);
    const pending = await q<any>(
      `select a.id, a.status, a.submitted_at, u.id as driver_id, u.full_name, u.email, u.phone, u.avatar_url
         from wasalni.driver_applications a join wasalni.users u on u.id = a.driver_id
        where a.status = 'pending' order by a.submitted_at asc limit 10`,
    );
    return {
      counts,
      active_trips: activeTrips,
      pending_applications: pending.map((p) => ({
        id: p.id,
        driver: { id: p.driver_id, full_name: p.full_name, email: p.email, phone: p.phone, avatar_url: p.avatar_url },
        status: p.status,
        submitted_at: new Date(p.submitted_at).toISOString(),
      })),
    };
  },
});

route({
  method: 'get',
  path: '/api/admin/fleet/live',
  tag: 'Admin',
  summary: 'Every bus with its last known position',
  auth: 'admin',
  query: z.object({ online_only: z.enum(['true', 'false']).default('false') }),
  handler: async ({ query }) => {
    const rows = await q<any>(
      `select u.id as driver_id, u.full_name, u.status, dp.is_online, dp.current_lat, dp.current_lng, dp.heading,
              dp.speed_mps, dp.location_updated_at, dp.total_trips, dp.rating,
              v.id as vehicle_id, v.plate_number, v.model, v.color, v.capacity,
              t.id as trip_id, t.status as trip_status, rt.name as route_name, rt.code as route_code, rt.color as route_color
         from wasalni.users u
         join wasalni.driver_profiles dp on dp.user_id = u.id
         left join wasalni.vehicles v on v.id = dp.vehicle_id
         left join lateral (
           select * from wasalni.trips tr where tr.driver_id = u.id and tr.status = 'active' order by tr.started_at desc limit 1
         ) t on true
         left join wasalni.bus_routes rt on rt.id = t.route_id
        where u.role = 'driver' ${query.online_only === 'true' ? 'and dp.is_online' : ''}
        order by dp.is_online desc, u.full_name`,
    );
    return {
      items: rows.map((r) => ({
        driver: { id: r.driver_id, full_name: r.full_name, status: r.status, total_trips: Number(r.total_trips), rating: Number(r.rating) },
        vehicle: r.vehicle_id ? { id: r.vehicle_id, plate_number: r.plate_number, model: r.model, color: r.color, capacity: Number(r.capacity) } : null,
        is_online: r.is_online,
        position:
          r.current_lat === null
            ? null
            : {
                lat: Number(r.current_lat),
                lng: Number(r.current_lng),
                heading: r.heading === null ? null : Number(r.heading),
                speed_mps: r.speed_mps === null ? null : Number(r.speed_mps),
                updated_at: r.location_updated_at ? new Date(r.location_updated_at).toISOString() : null,
                stale: r.location_updated_at ? Date.now() - new Date(r.location_updated_at).getTime() > 120_000 : true,
              },
        trip: r.trip_id ? { id: r.trip_id, status: r.trip_status, route_name: r.route_name, route_code: r.route_code, route_color: r.route_color } : null,
      })),
    };
  },
});

route({
  method: 'get',
  path: '/api/admin/driver-applications',
  tag: 'Admin',
  summary: 'Driver applications by status',
  auth: 'admin',
  query: z.object({ status: z.enum(['pending', 'approved', 'rejected']).default('pending') }),
  handler: async ({ query }) => {
    const rows = await q<any>(
      `select a.*, u.full_name, u.email, u.phone, u.avatar_url, u.status as account_status
         from wasalni.driver_applications a join wasalni.users u on u.id = a.driver_id
        where a.status = $1 order by a.submitted_at asc`,
      [query.status],
    );
    return {
      items: rows.map((r) => ({
        id: r.id,
        status: r.status,
        driver: { id: r.driver_id, full_name: r.full_name, email: r.email, phone: r.phone, avatar_url: r.avatar_url, account_status: r.account_status },
        documents: {
          national_id_front_url: r.national_id_front_url,
          national_id_back_url: r.national_id_back_url,
          license_front_url: r.license_front_url,
          license_back_url: r.license_back_url,
          photo_url: r.photo_url,
        },
        rejection_reason: r.rejection_reason,
        submitted_at: r.submitted_at ? new Date(r.submitted_at).toISOString() : null,
        reviewed_at: r.reviewed_at ? new Date(r.reviewed_at).toISOString() : null,
      })),
    };
  },
});

route({
  method: 'get',
  path: '/api/admin/driver-applications/:id',
  tag: 'Admin',
  summary: 'One application with its documents',
  auth: 'admin',
  params: z.object({ id: z.string().uuid() }),
  handler: async ({ params }) => {
    const r = await one<any>(
      `select a.*, u.full_name, u.email, u.phone, u.avatar_url, u.status as account_status, u.created_at as registered_at
         from wasalni.driver_applications a join wasalni.users u on u.id = a.driver_id where a.id = $1`,
      [params.id],
    );
    if (!r) throw notFound('الطلب غير موجود');
    return {
      id: r.id,
      status: r.status,
      driver: { id: r.driver_id, full_name: r.full_name, email: r.email, phone: r.phone, avatar_url: r.avatar_url, account_status: r.account_status, registered_at: new Date(r.registered_at).toISOString() },
      documents: {
        national_id_front_url: r.national_id_front_url,
        national_id_back_url: r.national_id_back_url,
        license_front_url: r.license_front_url,
        license_back_url: r.license_back_url,
        photo_url: r.photo_url,
      },
      rejection_reason: r.rejection_reason,
      submitted_at: r.submitted_at ? new Date(r.submitted_at).toISOString() : null,
      reviewed_at: r.reviewed_at ? new Date(r.reviewed_at).toISOString() : null,
    };
  },
});

route({
  method: 'post',
  path: '/api/admin/driver-applications/:id/approve',
  tag: 'Admin',
  summary: 'Approve a driver',
  auth: 'admin',
  params: z.object({ id: z.string().uuid() }),
  handler: async ({ user, params }) => {
    const app = await one<any>(`select * from wasalni.driver_applications where id = $1`, [params.id]);
    if (!app) throw notFound('الطلب غير موجود');
    if (app.status === 'approved') return { application_id: app.id, status: 'approved' };
    if (!app.national_id_front_url || !app.license_front_url || !app.photo_url) {
      throw badRequest('المستندات ناقصة، مش ممكن الموافقة قبل رفعها');
    }
    await tx(async (c) => {
      await c.query(`update wasalni.driver_applications set status = 'approved', reviewed_at = now(), reviewed_by = $2, rejection_reason = null where id = $1`, [params.id, user!.id]);
      await c.query(`update wasalni.users set status = 'active', updated_at = now() where id = $1`, [app.driver_id]);
      await c.query(`insert into wasalni.driver_profiles (user_id) values ($1) on conflict (user_id) do nothing`, [app.driver_id]);
    });
    await notify(app.driver_id, { type: 'driver_approved', title: 'تم تفعيل حسابك', body: 'مستنداتك اتقبلت. تقدر تبدأ وردياتك دلوقتي.', data: { application_id: app.id } });
    return { application_id: app.id, status: 'approved' };
  },
});

route({
  method: 'post',
  path: '/api/admin/driver-applications/:id/reject',
  tag: 'Admin',
  summary: 'Reject a driver application with a reason',
  auth: 'admin',
  params: z.object({ id: z.string().uuid() }),
  body: z.object({ reason: z.string().trim().min(3).max(300) }),
  handler: async ({ user, params, body }) => {
    const app = await one<any>(`select * from wasalni.driver_applications where id = $1`, [params.id]);
    if (!app) throw notFound('الطلب غير موجود');
    await q(
      `update wasalni.driver_applications set status = 'rejected', rejection_reason = $2, reviewed_at = now(), reviewed_by = $3 where id = $1`,
      [params.id, body.reason, user!.id],
    );
    await notify(app.driver_id, { type: 'driver_rejected', title: 'الطلب محتاج تعديل', body: body.reason, data: { application_id: app.id } });
    return { application_id: app.id, status: 'rejected', reason: body.reason };
  },
});

route({
  method: 'get',
  path: '/api/admin/drivers',
  tag: 'Admin',
  summary: 'Drivers with their vehicle, state and application status',
  auth: 'admin',
  query: z.object({ q: z.string().trim().optional(), page: z.string().optional(), limit: z.string().optional() }),
  handler: async ({ query }) => {
    const { page, limit, offset } = pagination(query);
    const params: unknown[] = [];
    let where = `where u.role = 'driver'`;
    if (query.q) {
      params.push(`%${query.q}%`);
      where += ` and (u.full_name ilike $${params.length} or u.email ilike $${params.length} or u.phone ilike $${params.length})`;
    }
    const rows = await q<any>(
      `select u.id, u.full_name, u.email, u.phone, u.status, u.avatar_url, u.created_at,
              a.status as application_status, dp.is_online, dp.total_trips, dp.rating,
              v.plate_number, v.capacity
         from wasalni.users u
         left join wasalni.driver_applications a on a.driver_id = u.id
         left join wasalni.driver_profiles dp on dp.user_id = u.id
         left join wasalni.vehicles v on v.id = dp.vehicle_id
         ${where}
        order by u.created_at desc limit ${limit} offset ${offset}`,
      params,
    );
    const total = await one<{ count: string }>(`select count(*)::text as count from wasalni.users u ${where}`, params);
    return list(
      rows.map((r) => ({
        id: r.id,
        full_name: r.full_name,
        email: r.email,
        phone: r.phone,
        status: r.status,
        avatar_url: r.avatar_url,
        application_status: r.application_status,
        is_online: r.is_online ?? false,
        total_trips: Number(r.total_trips ?? 0),
        rating: r.rating === null || r.rating === undefined ? null : Number(r.rating),
        vehicle: r.plate_number ? { plate_number: r.plate_number, capacity: Number(r.capacity) } : null,
        created_at: new Date(r.created_at).toISOString(),
      })),
      Number(total?.count ?? 0),
      page,
      limit,
    );
  },
});

route({
  method: 'get',
  path: '/api/admin/passengers',
  tag: 'Admin',
  summary: 'Passengers with ride counts',
  auth: 'admin',
  query: z.object({ q: z.string().trim().optional(), page: z.string().optional(), limit: z.string().optional() }),
  handler: async ({ query }) => {
    const { page, limit, offset } = pagination(query);
    const params: unknown[] = [];
    let where = `where u.role = 'passenger'`;
    if (query.q) {
      params.push(`%${query.q}%`);
      where += ` and (u.full_name ilike $${params.length} or u.email ilike $${params.length} or u.phone ilike $${params.length})`;
    }
    const rows = await q<any>(
      `select u.id, u.full_name, u.email, u.phone, u.status, u.avatar_url, u.created_at,
              (select count(*) from wasalni.ride_requests r where r.passenger_id = u.id and r.status = 'completed')::int as rides
         from wasalni.users u ${where}
        order by u.created_at desc limit ${limit} offset ${offset}`,
      params,
    );
    const total = await one<{ count: string }>(`select count(*)::text as count from wasalni.users u ${where}`, params);
    return list(
      rows.map((r) => ({
        id: r.id,
        full_name: r.full_name,
        email: r.email,
        phone: r.phone,
        status: r.status,
        avatar_url: r.avatar_url,
        completed_rides: Number(r.rides ?? 0),
        created_at: new Date(r.created_at).toISOString(),
      })),
      Number(total?.count ?? 0),
      page,
      limit,
    );
  },
});

route({
  method: 'get',
  path: '/api/admin/users/:id',
  tag: 'Admin',
  summary: 'One account in full (driver or passenger)',
  auth: 'admin',
  params: z.object({ id: z.string().uuid() }),
  handler: async ({ params }) => {
    const u = await one<any>(`select * from wasalni.users where id = $1`, [params.id]);
    if (!u) throw notFound('الحساب غير موجود');
    const application = await one<any>(`select * from wasalni.driver_applications where driver_id = $1`, [params.id]);
    const profile = await one<any>(`select * from wasalni.driver_profiles where user_id = $1`, [params.id]);
    const rides = await listRideRequests(`where r.passenger_id = $1`, [params.id], 'r.created_at desc', 20);
    const trips = u.role === 'driver' ? await listTrips(`where t.driver_id = $1`, [params.id], 't.created_at desc', 20) : [];
    return {
      user: { id: u.id, role: u.role, full_name: u.full_name, email: u.email, phone: u.phone, status: u.status, avatar_url: u.avatar_url, created_at: new Date(u.created_at).toISOString(), email_verified_at: u.email_verified_at ? new Date(u.email_verified_at).toISOString() : null },
      application: application
        ? { id: application.id, status: application.status, rejection_reason: application.rejection_reason, submitted_at: application.submitted_at, documents: { national_id_front_url: application.national_id_front_url, national_id_back_url: application.national_id_back_url, license_front_url: application.license_front_url, license_back_url: application.license_back_url, photo_url: application.photo_url } }
        : null,
      driver_profile: profile ? { is_online: profile.is_online, total_trips: Number(profile.total_trips), rating: Number(profile.rating), location: profile.current_lat === null ? null : { lat: Number(profile.current_lat), lng: Number(profile.current_lng), updated_at: profile.location_updated_at } } : null,
      recent_rides: rides,
      recent_trips: trips,
    };
  },
});

route({
  method: 'post',
  path: '/api/admin/users/:id/suspend',
  tag: 'Admin',
  summary: 'Suspend a driver or a passenger',
  description: 'Suspension is enforced on the server: the next request with that account’s token is refused with 403 account_suspended, and every refresh token is revoked.',
  auth: 'admin',
  params: z.object({ id: z.string().uuid() }),
  body: z.object({ reason: z.string().trim().max(300).optional() }),
  handler: async ({ user, params, body }) => {
    const target = await one<any>(`select id, role, status from wasalni.users where id = $1`, [params.id]);
    if (!target) throw notFound('الحساب غير موجود');
    if (target.role === 'admin') throw badRequest('مش ممكن توقف حساب أدمن');
    if (target.status === 'suspended') return { user_id: target.id, status: 'suspended' };
    await tx(async (c) => {
      await c.query(`update wasalni.users set status = 'suspended', token_version = token_version + 1, updated_at = now() where id = $1`, [params.id]);
      await c.query(`update wasalni.refresh_tokens set revoked_at = now() where user_id = $1 and revoked_at is null`, [params.id]);
      await c.query(`update wasalni.driver_profiles set is_online = false where user_id = $1`, [params.id]);
      await c.query(`insert into wasalni.audit_log (actor_id, action, entity, entity_id, details) values ($1,'suspend','user',$2,$3)`, [user!.id, params.id, JSON.stringify({ reason: body.reason ?? null })]);
    });
    await notify(target.id, { type: 'account_suspended', title: 'تم إيقاف الحساب', body: body.reason || 'تم إيقاف حسابك. تواصل مع إدارة الأسطول.' });
    return { user_id: target.id, status: 'suspended' };
  },
});

route({
  method: 'post',
  path: '/api/admin/users/:id/activate',
  tag: 'Admin',
  summary: 'Lift a suspension',
  auth: 'admin',
  params: z.object({ id: z.string().uuid() }),
  handler: async ({ user, params }) => {
    const target = await one<any>(`select id, status from wasalni.users where id = $1`, [params.id]);
    if (!target) throw notFound('الحساب غير موجود');
    await tx(async (c) => {
      await c.query(`update wasalni.users set status = 'active', updated_at = now() where id = $1`, [params.id]);
      await c.query(`insert into wasalni.audit_log (actor_id, action, entity, entity_id) values ($1,'activate','user',$2)`, [user!.id, params.id]);
    });
    await notify(target.id, { type: 'account_active', title: 'تم تفعيل الحساب', body: 'حسابك رجع شغال.' });
    return { user_id: target.id, status: 'active' };
  },
});

route({
  method: 'get',
  path: '/api/admin/trips',
  tag: 'Admin',
  summary: 'Trips by status',
  auth: 'admin',
  query: z.object({ status: z.enum(['scheduled', 'active', 'completed', 'cancelled']).optional(), limit: z.string().optional() }),
  handler: async ({ query }) => {
    const limit = Math.min(100, Number(query.limit ?? 50) || 50);
    if (query.status) return { items: await listTrips(`where t.status = $1`, [query.status], 't.created_at desc', limit) };
    return { items: await listTrips('', [], 't.created_at desc', limit) };
  },
});

route({
  method: 'post',
  path: '/api/admin/trips',
  tag: 'Admin',
  summary: 'Put a driver on a route with a vehicle',
  description:
    'Creates a scheduled trip: the admin picks the route, an approved driver and a vehicle. The seats come from the vehicle capacity.',
  auth: 'admin',
  body: z.object({
    route_id: z.string().uuid(),
    driver_id: z.string().uuid(),
    vehicle_id: z.string().uuid(),
    scheduled_for: z.string().datetime().optional(),
  }),
  handler: async ({ body }) => {
    const route = await one<any>(`select id from wasalni.bus_routes where id = $1 and is_active`, [body.route_id]);
    if (!route) throw notFound('الخط غير موجود أو مش متاح');
    const driver = await one<any>(
      `select u.id, a.status as application_status
         from wasalni.users u
         left join wasalni.driver_applications a on a.driver_id = u.id
        where u.id = $1 and u.role = 'driver'`,
      [body.driver_id],
    );
    if (!driver) throw notFound('السائق غير موجود');
    if (driver.application_status !== 'approved') throw badRequest('السائق لسه مااتوافقش عليه');
    const vehicle = await one<any>(`select id, capacity from wasalni.vehicles where id = $1`, [body.vehicle_id]);
    if (!vehicle) throw notFound('الأتوبيس غير موجود');
    const open = await one(
      `select 1 from wasalni.trips where driver_id = $1 and status in ('scheduled','active')`,
      [body.driver_id],
    );
    if (open) throw conflict('السائق عنده رحلة مفتوحة بالفعل', 'driver_busy');
    const row = await one<any>(
      `insert into wasalni.trips (route_id, driver_id, vehicle_id, status, seats_total, seats_taken, scheduled_for)
       values ($1, $2, $3, 'scheduled', $4, 0, $5) returning id`,
      [body.route_id, body.driver_id, body.vehicle_id, Number(vehicle.capacity), body.scheduled_for ?? null],
    );
    return { trip: await loadTrip(row!.id) };
  },
});

route({
  method: 'post',
  path: '/api/admin/trips/:id/board',
  tag: 'Admin',
  summary: 'Board one passenger on a trip (admin override)',
  auth: 'admin',
  params: z.object({ id: z.string().uuid() }),
  handler: async ({ params }) => {
    const trip = await one<any>(`select id, seats_total, seats_taken, status from wasalni.trips where id = $1`, [params.id]);
    if (!trip) throw notFound('الرحلة غير موجودة');
    if (trip.status === 'completed' || trip.status === 'cancelled') throw badRequest('الرحلة خلصت');
    if (Number(trip.seats_taken) + 1 > Number(trip.seats_total)) throw badRequest('الأتوبيس مليان');
    await q(`update wasalni.trips set seats_taken = seats_taken + 1 where id = $1`, [params.id]);
    return { trip: await loadTrip(params.id) };
  },
});

route({
  method: 'post',
  path: '/api/admin/trips/:id/alight',
  tag: 'Admin',
  summary: 'Take one passenger off a trip (admin override)',
  auth: 'admin',
  params: z.object({ id: z.string().uuid() }),
  handler: async ({ params }) => {
    const trip = await one<any>(`select id, seats_taken from wasalni.trips where id = $1`, [params.id]);
    if (!trip) throw notFound('الرحلة غير موجودة');
    if (Number(trip.seats_taken) <= 0) throw badRequest('مفيش ركاب على الرحلة');
    await q(`update wasalni.trips set seats_taken = greatest(0, seats_taken - 1) where id = $1`, [params.id]);
    return { trip: await loadTrip(params.id) };
  },
});

route({
  method: 'get',
  path: '/api/admin/trips/:id',
  tag: 'Admin',
  summary: 'One trip with its manifest',
  auth: 'admin',
  params: z.object({ id: z.string().uuid() }),
  handler: async ({ params }) => {
    const trip = await loadTrip(params.id);
    if (!trip) throw notFound('الرحلة غير موجودة');
    const riders = await listRideRequests(`where r.trip_id = $1`, [params.id], 'r.created_at asc', 100);
    return { ...trip, riders };
  },
});

route({
  method: 'get',
  path: '/api/admin/requests',
  tag: 'Admin',
  summary: 'Ride requests by status',
  auth: 'admin',
  query: z.object({ status: z.enum(['pending', 'accepted', 'declined', 'expired', 'cancelled', 'completed']).optional(), limit: z.string().optional() }),
  handler: async ({ query }) => {
    const limit = Math.min(100, Number(query.limit ?? 50) || 50);
    if (query.status) return { items: await listRideRequests(`where r.status = $1`, [query.status], 'r.created_at desc', limit) };
    return { items: await listRideRequests('', [], 'r.created_at desc', limit) };
  },
});

route({
  method: 'get',
  path: '/api/admin/requests/:id',
  tag: 'Admin',
  summary: 'One ride request',
  auth: 'admin',
  params: z.object({ id: z.string().uuid() }),
  handler: async ({ params }) => {
    const request = await loadRideRequest(params.id);
    if (!request) throw notFound('الطلب غير موجود');
    return { request };
  },
});

route({
  method: 'post',
  path: '/api/admin/routes',
  tag: 'Admin',
  summary: 'Create a bus route',
  auth: 'admin',
  body: z.object({
    name: z.string().trim().min(2).max(120),
    code: z.string().trim().max(20).optional(),
    direction: z.enum(['outbound', 'inbound']).default('outbound'),
    color: z.string().trim().max(20).optional(),
  }),
  handler: async ({ body }) => {
    if (body.code) {
      const exists = await one(`select 1 from wasalni.bus_routes where code = $1`, [body.code]);
      if (exists) throw conflict('كود الخط مستخدم', 'code_taken');
    }
    const row = await one<any>(
      `insert into wasalni.bus_routes (name, code, direction, color) values ($1,$2,$3,$4) returning *`,
      [body.name, body.code ?? null, body.direction, body.color ?? null],
    );
    return { route: { id: row!.id, name: row!.name, code: row!.code, direction: row!.direction, color: row!.color, is_active: row!.is_active } };
  },
});

route({
  method: 'patch',
  path: '/api/admin/routes/:id',
  tag: 'Admin',
  summary: 'Rename, recolour or deactivate a route',
  auth: 'admin',
  params: z.object({ id: z.string().uuid() }),
  body: z.object({
    name: z.string().trim().min(2).max(120).optional(),
    code: z.string().trim().max(20).optional(),
    direction: z.enum(['outbound', 'inbound']).optional(),
    color: z.string().trim().max(20).optional(),
    is_active: z.boolean().optional(),
  }),
  handler: async ({ params, body }) => {
    const row = await one<any>(
      `update wasalni.bus_routes set
         name = coalesce($2, name), code = coalesce($3, code), direction = coalesce($4, direction),
         color = coalesce($5, color), is_active = coalesce($6, is_active)
       where id = $1 returning *`,
      [params.id, body.name ?? null, body.code ?? null, body.direction ?? null, body.color ?? null, body.is_active ?? null],
    );
    if (!row) throw notFound('الخط غير موجود');
    return { route: { id: row.id, name: row.name, code: row.code, direction: row.direction, color: row.color, is_active: row.is_active } };
  },
});

route({
  method: 'post',
  path: '/api/admin/routes/:id/stations',
  tag: 'Admin',
  summary: 'Add a station to a route',
  auth: 'admin',
  params: z.object({ id: z.string().uuid() }),
  body: z.object({
    name: z.string().trim().min(2).max(120),
    lat: z.number().min(-90).max(90).optional(),
    lng: z.number().min(-180).max(180).optional(),
    sequence: z.number().int().min(1).optional(),
  }),
  handler: async ({ params, body }) => {
    const route = await one(`select id from wasalni.bus_routes where id = $1`, [params.id]);
    if (!route) throw notFound('الخط غير موجود');
    // Inserting in the middle has to move the stations after it out of the way,
    // in one transaction: a sequence is unique per route, so a plain insert at a
    // taken position used to fail with a 500.
    const row = await tx(async (client) => {
      const nextRow = await client.query<{ next: number }>(
        `select coalesce(max(sequence),0)::int + 1 as next from wasalni.stations where route_id = $1`,
        [params.id],
      );
      const sequence = body.sequence ?? nextRow.rows[0]?.next ?? 1;
      await client.query(
        `update wasalni.stations set sequence = -sequence where route_id = $1 and sequence >= $2`,
        [params.id, sequence],
      );
      await client.query(
        `update wasalni.stations set sequence = -sequence + 1 where route_id = $1 and sequence <= $2`,
        [params.id, -sequence],
      );
      const inserted = await client.query(
        `insert into wasalni.stations (route_id, name, lat, lng, sequence) values ($1,$2,$3,$4,$5) returning *`,
        [params.id, body.name, body.lat ?? null, body.lng ?? null, sequence],
      );
      return inserted.rows[0];
    });
    await q(`delete from wasalni.route_shapes where station_ids like '%' || $1 || '%'`, [route.id]);
    return { station: { id: row.id, route_id: row.route_id, name: row.name, lat: row.lat === null ? null : Number(row.lat), lng: row.lng === null ? null : Number(row.lng), sequence: Number(row.sequence) } };
  },
});

route({
  method: 'patch',
  path: '/api/admin/stations/:id',
  tag: 'Admin',
  summary: 'Move or rename a station, or change its place in the order',
  auth: 'admin',
  params: z.object({ id: z.string().uuid() }),
  body: z.object({
    name: z.string().trim().min(2).max(120).optional(),
    lat: z.number().min(-90).max(90).nullable().optional(),
    lng: z.number().min(-180).max(180).nullable().optional(),
    sequence: z.number().int().min(1).optional(),
  }),
  handler: async ({ params, body }) => {
    const row = await one<any>(
      `update wasalni.stations set
         name = coalesce($2, name),
         lat = case when $3::boolean then $4 else lat end,
         lng = case when $3::boolean then $5 else lng end,
         sequence = coalesce($6, sequence)
       where id = $1 returning *`,
      [params.id, body.name ?? null, body.lat !== undefined, body.lat ?? null, body.lng ?? null, body.sequence ?? null],
    );
    if (!row) throw notFound('المحطة غير موجودة');
    await q(`delete from wasalni.route_shapes where station_ids like '%' || $1 || '%'`, [row.id]);
    return { station: { id: row.id, route_id: row.route_id, name: row.name, lat: row.lat === null ? null : Number(row.lat), lng: row.lng === null ? null : Number(row.lng), sequence: Number(row.sequence) } };
  },
});

route({
  method: 'delete',
  path: '/api/admin/stations/:id',
  tag: 'Admin',
  summary: 'Remove a station',
  auth: 'admin',
  params: z.object({ id: z.string().uuid() }),
  handler: async ({ params }) => {
    // A station a running trip is standing at, or one a passenger is waiting
    // at, cannot go: the trip's current_station_id would point at nothing and
    // an open request would lose its pickup. Refused, not silently cascaded.
    const running = await one<any>(
      `select id from wasalni.trips where current_station_id = $1 and status in ('scheduled','active') order by created_at desc limit 1`,
      [params.id],
    );
    if (running) {
      throw new ApiError(
        409,
        'station_in_use',
        'المحطة عليها رحلة شغالة دلوقتي، اقفل الرحلة أو خلّي الأتوبيس يعديها الأول',
        { trip_id: running.id, reason: 'active_trip' },
      );
    }
    const waiting = await one<any>(
      `select id from wasalni.ride_requests
        where (pickup_station_id = $1 or dropoff_station_id = $1)
          and status in ('pending','accepted')
        order by created_at desc limit 1`,
      [params.id],
    );
    if (waiting) {
      throw new ApiError(
        409,
        'station_in_use',
        'في طلبات رحلات مفتوحة على المحطة دي، اقفلها الأول',
        { request_id: waiting.id, reason: 'open_requests' },
      );
    }
    // Removing a station closes the gap in the order, so the remaining stations
    // read 1..n again instead of keeping a hole where the removed one was.
    const row = await tx(async (client) => {
      const deleted = await client.query<{ id: string; route_id: string }>(
        `delete from wasalni.stations where id = $1 returning id, route_id`,
        [params.id],
      );
      const removed = deleted.rows[0];
      if (!removed) return null;
      await client.query(
        `with ordered as (
           select id, row_number() over (order by sequence) as rn
           from wasalni.stations where route_id = $1
         )
         update wasalni.stations s set sequence = ordered.rn
         from ordered where s.id = ordered.id`,
        [removed.route_id],
      );
      return removed;
    });
    if (!row) throw notFound('المحطة غير موجودة');
    await q(`delete from wasalni.route_shapes where station_ids like '%' || $1 || '%'`, [params.id]);
    return { deleted: true };
  },
});

route({
  method: 'get',
  path: '/api/admin/vehicles',
  tag: 'Admin',
  summary: 'The fleet',
  auth: 'admin',
  handler: async () => {
    const rows = await q<any>(
      `select v.*, u.full_name as driver_name from wasalni.vehicles v left join wasalni.users u on u.id = v.driver_id order by v.created_at desc`,
    );
    return {
      items: rows.map((v) => ({ id: v.id, plate_number: v.plate_number, model: v.model, color: v.color, capacity: Number(v.capacity), is_active: v.is_active, driver: v.driver_id ? { id: v.driver_id, full_name: v.driver_name } : null })),
    };
  },
});

route({
  method: 'post',
  path: '/api/admin/vehicles',
  tag: 'Admin',
  summary: 'Add a bus and assign it to a driver',
  auth: 'admin',
  body: z.object({
    plate_number: z.string().trim().min(3).max(20),
    driver_id: z.string().uuid().optional(),
    model: z.string().trim().max(60).optional(),
    color: z.string().trim().max(30).optional(),
    capacity: z.number().int().min(1).max(80).default(14),
  }),
  handler: async ({ body }) => {
    const exists = await one(`select 1 from wasalni.vehicles where lower(plate_number) = lower($1)`, [body.plate_number]);
    if (exists) throw conflict('اللوحة مسجلة بالفعل', 'plate_taken');
    if (body.driver_id) {
      const driver = await one(`select 1 from wasalni.users where id = $1 and role = 'driver'`, [body.driver_id]);
      if (!driver) throw notFound('السائق غير موجود');
    }
    const row = await one<any>(
      `insert into wasalni.vehicles (driver_id, plate_number, model, color, capacity) values ($1,$2,$3,$4,$5) returning *`,
      [body.driver_id ?? null, body.plate_number, body.model ?? null, body.color ?? null, body.capacity],
    );
    if (body.driver_id) {
      await q(`update wasalni.driver_profiles set vehicle_id = coalesce(vehicle_id, $2) where user_id = $1`, [body.driver_id, row!.id]);
    }
    return { vehicle: { id: row!.id, plate_number: row!.plate_number, model: row!.model, color: row!.color, capacity: Number(row!.capacity), driver_id: row!.driver_id } };
  },
});

route({
  method: 'patch',
  path: '/api/admin/vehicles/:id',
  tag: 'Admin',
  summary: 'Edit a bus: plate, model, colour, seats, or the driver it belongs to',
  description:
    'Every field is optional and only the ones sent change. Changing the seats does not rewrite a trip already running: a trip keeps the seat count it started with.',
  auth: 'admin',
  params: z.object({ id: z.string().uuid() }),
  body: z.object({
    plate_number: z.string().trim().min(3).max(20).optional(),
    model: z.string().trim().max(60).nullable().optional(),
    color: z.string().trim().max(30).nullable().optional(),
    capacity: z.number().int().min(1).max(80).optional(),
    driver_id: z.string().uuid().nullable().optional(),
    is_active: z.boolean().optional(),
  }),
  handler: async ({ params, body }) => {
    const current = await one<any>(`select id from wasalni.vehicles where id = $1`, [params.id]);
    if (!current) throw notFound('الحافلة غير موجودة');
    if (body.plate_number) {
      const taken = await one(`select 1 from wasalni.vehicles where lower(plate_number) = lower($1) and id <> $2`, [
        body.plate_number,
        params.id,
      ]);
      if (taken) throw conflict('اللوحة مسجلة بالفعل', 'plate_taken');
    }
    if (body.driver_id) {
      const driver = await one(`select 1 from wasalni.users where id = $1 and role = 'driver'`, [body.driver_id]);
      if (!driver) throw notFound('السائق غير موجود');
    }
    const row = await one<any>(
      `update wasalni.vehicles set
         plate_number = coalesce($2, plate_number),
         model = case when $3::boolean then $4 else model end,
         color = case when $5::boolean then $6 else color end,
         capacity = coalesce($7, capacity),
         driver_id = case when $8::boolean then $9::uuid else driver_id end,
         is_active = coalesce($10, is_active)
       where id = $1 returning *`,
      [
        params.id,
        body.plate_number ?? null,
        body.model !== undefined,
        body.model ?? null,
        body.color !== undefined,
        body.color ?? null,
        body.capacity ?? null,
        body.driver_id !== undefined,
        body.driver_id ?? null,
        body.is_active ?? null,
      ],
    );
    if (!row) throw notFound('الحافلة غير موجودة');
    if (body.driver_id) {
      await q(`update wasalni.driver_profiles set vehicle_id = coalesce(vehicle_id, $2), updated_at = now() where user_id = $1`, [
        body.driver_id,
        row.id,
      ]);
    }
    const driver = row.driver_id
      ? await one<any>(`select full_name from wasalni.users where id = $1`, [row.driver_id])
      : null;
    return {
      vehicle: {
        id: row.id,
        plate_number: row.plate_number,
        model: row.model,
        color: row.color,
        capacity: Number(row.capacity),
        is_active: row.is_active,
        driver: row.driver_id ? { id: row.driver_id, full_name: driver?.full_name ?? null } : null,
      },
    };
  },
});

route({
  method: 'delete',
  path: '/api/admin/vehicles/:id',
  tag: 'Admin',
  summary: 'Remove a bus from the fleet',
  description:
    'Refused with 409 vehicle_in_use while a trip on that bus is scheduled or running. Finished trips keep their record with the bus link cleared.',
  auth: 'admin',
  params: z.object({ id: z.string().uuid() }),
  handler: async ({ params }) => {
    const vehicle = await one<any>(`select id, plate_number from wasalni.vehicles where id = $1`, [params.id]);
    if (!vehicle) throw notFound('الحافلة غير موجودة');
    const live = await one<any>(
      `select id, status from wasalni.trips where vehicle_id = $1 and status in ('scheduled','active') order by created_at desc limit 1`,
      [params.id],
    );
    if (live) {
      throw new ApiError(
        409,
        'vehicle_in_use',
        live.status === 'active'
          ? 'الحافلة عليها رحلة جارية، اقفل الرحلة الأول'
          : 'الحافلة عليها رحلة مجدولة، ألغها أو اقفلها الأول',
        { trip_id: live.id, trip_status: live.status },
      );
    }
    await tx(async (c) => {
      // The driver's own slot points at the bus; clear it so the profile does not
      // hold a dangling id, then remove the row.
      await c.query(`update wasalni.driver_profiles set vehicle_id = null, updated_at = now() where vehicle_id = $1`, [params.id]);
      await c.query(`delete from wasalni.vehicles where id = $1`, [params.id]);
    });
    return { deleted: true, id: params.id, plate_number: vehicle.plate_number };
  },
});

route({
  method: 'delete',
  path: '/api/admin/threads/:id',
  tag: 'Admin',
  summary: 'Remove a chat thread that never had a message',
  description:
    'Only an empty thread goes: a conversation with even one message is refused with 409 thread_has_messages, because it is part of a ride the fleet may need to look at. Used to clear the empty threads the demo trips leave behind.',
  auth: 'admin',
  params: z.object({ id: z.string().uuid() }),
  handler: async ({ params }) => {
    const thread = await one<any>(`select id from wasalni.chat_threads where id = $1`, [params.id]);
    if (!thread) throw notFound('المحادثة غير موجودة');
    const messages = await one<{ n: number }>(`select count(*)::int as n from wasalni.chat_messages where thread_id = $1`, [params.id]);
    if (Number(messages?.n ?? 0) > 0) {
      throw new ApiError(409, 'thread_has_messages', 'المحادثة فيها رسايل، مش هتتحذف', { messages: Number(messages?.n ?? 0) });
    }
    await q(`delete from wasalni.chat_threads where id = $1`, [params.id]);
    return { deleted: true, id: params.id };
  },
});

route({
  method: 'post',
  path: '/api/admin/threads/:id/tidy',
  tag: 'Admin',
  summary: 'Collapse a run of identical messages into the first one',
  description:
    'Demo data only: when the same body repeats back to back, the repeats are removed and the first one stays, so a conversation reads like a conversation. The thread itself and every distinct message are kept.',
  auth: 'admin',
  params: z.object({ id: z.string().uuid() }),
  handler: async ({ params }) => {
    const thread = await one<any>(`select id from wasalni.chat_threads where id = $1`, [params.id]);
    if (!thread) throw notFound('المحادثة غير موجودة');
    // Keep the first copy of each body per sender, drop the rest: the earliest
    // one is the one that belongs in the story.
    const removed = await q<{ id: string }>(
      `with ranked as (
         select id, row_number() over (partition by sender_id, body order by sent_at, id) as rn
         from wasalni.chat_messages where thread_id = $1
       )
       delete from wasalni.chat_messages m
        using ranked r
        where m.id = r.id and r.rn > 1
        returning m.id`,
      [params.id],
    );
    return { tidied: true, removed: removed.length };
  },
});

route({
  method: 'delete',
  path: '/api/admin/users/:id',
  tag: 'Admin',
  summary: 'Delete an account that never used the service',
  description:
    'Refused for an admin account, for your own account, and for anyone with a trip, a ride request, a vehicle or a support thread: those hold history the fleet may need. Everything that hangs off the account (sessions, notifications, saved places, documents, chat) goes with it.',
  auth: 'admin',
  params: z.object({ id: z.string().uuid() }),
  handler: async ({ params, user }) => {
    if (params.id === user!.id) throw badRequest('مش هتقدر تحذف حسابك انت');
    const target = await one<any>(`select id, role, email, full_name from wasalni.users where id = $1`, [params.id]);
    if (!target) throw notFound('الحساب غير موجود');
    if (target.role === 'admin') throw conflict('حساب مدير، مش هيتحذف من هنا', 'account_is_admin');
    const used = await one<any>(
      `select
         (select count(*) from wasalni.trips where driver_id = $1)::int as trips,
         (select count(*) from wasalni.ride_requests where passenger_id = $1 or driver_id = $1)::int as requests,
         (select count(*) from wasalni.vehicles where driver_id = $1)::int as vehicles,
         (select count(*) from wasalni.support_threads where user_id = $1)::int as threads`,
      [params.id],
    );
    const total = Number(used?.trips ?? 0) + Number(used?.requests ?? 0) + Number(used?.vehicles ?? 0) + Number(used?.threads ?? 0);
    if (total > 0) {
      throw new ApiError(409, 'account_in_use', 'الحساب عليه رحلات أو عربيات أو محادثات، مش هيتحذف', {
        trips: used?.trips,
        requests: used?.requests,
        vehicles: used?.vehicles,
        threads: used?.threads,
      });
    }
    await tx(async (c) => {
      await c.query(`delete from wasalni.verification_codes where user_id = $1`, [params.id]);
      await c.query(`delete from wasalni.refresh_tokens where user_id = $1`, [params.id]);
      await c.query(`delete from wasalni.users where id = $1`, [params.id]);
    });
    return { deleted: true, id: params.id, email: target.email };
  },
});

route({
  method: 'get',
  path: '/api/admin/reports/daily',
  tag: 'Admin',
  summary: 'Last 14 days: trips, riders, requests',
  auth: 'admin',
  handler: async () => {
    const rows = await q<any>(
      `select to_char(d.day, 'YYYY-MM-DD') as day,
              (select count(*) from wasalni.trips t where date_trunc('day', t.created_at) = d.day)::int as trips,
              (select coalesce(sum(r.passengers_count),0) from wasalni.ride_requests r where date_trunc('day', r.created_at) = d.day and r.status in ('accepted','completed'))::int as riders,
              (select count(*) from wasalni.ride_requests r where date_trunc('day', r.created_at) = d.day)::int as requests
         from generate_series(date_trunc('day', now()) - interval '13 days', date_trunc('day', now()), interval '1 day') as d(day)
        order by d.day`,
    );
    return { items: rows };
  },
});

route({
  method: 'get',
  path: '/api/admin/eta/observations',
  tag: 'Admin',
  summary: 'What the ETA has learned: expected vs actual per stretch, by hour and day type',
  description: 'The rows the learned correction is built from, for auditing an ETA and for clearing demo data before real trips fill it.',
  auth: 'admin',
  query: z.object({ route_id: z.string().uuid().optional(), limit: z.string().optional() }),
  handler: async ({ query }) => {
    const limit = Math.min(Number(query.limit ?? 100), 500);
    const rows = await q<any>(
      `select s.id, s.route_id, s.trip_id, s.hour_of_day, s.day_type,
              f.name as from_name, t.name as to_name,
              s.expected_minutes, s.actual_minutes, s.created_at
         from wasalni.segment_observations s
         join wasalni.stations f on f.id = s.from_station_id
         join wasalni.stations t on t.id = s.to_station_id
        ${query.route_id ? 'where s.route_id = $1' : ''}
        order by s.created_at desc limit ${limit}`,
      query.route_id ? [query.route_id] : [],
    );
    return {
      items: rows.map((r) => ({
        id: Number(r.id),
        route_id: r.route_id,
        trip_id: r.trip_id,
        hour_of_day: Number(r.hour_of_day),
        day_type: r.day_type,
        from: r.from_name,
        to: r.to_name,
        expected_minutes: Number(r.expected_minutes),
        actual_minutes: Number(r.actual_minutes),
        ratio: Number(r.expected_minutes) > 0 ? Number((Number(r.actual_minutes) / Number(r.expected_minutes)).toFixed(2)) : null,
        created_at: new Date(r.created_at).toISOString(),
      })),
      count: rows.length,
    };
  },
});

route({
  method: 'delete',
  path: '/api/admin/eta/observations/:id',
  tag: 'Admin',
  summary: 'Drop one learned observation',
  auth: 'admin',
  params: z.object({ id: z.string() }),
  handler: async ({ params }) => {
    const row = await one<any>(`delete from wasalni.segment_observations where id = $1 returning id`, [params.id]);
    if (!row) throw notFound('المشاهدة غير موجودة');
    return { deleted: true, id: Number(row.id) };
  },
});
