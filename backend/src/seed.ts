import { pool, one, q, tx } from './db';
import { hashPassword } from './auth';
import { runMigrations } from './migrate';

/**
 * Demo data for the three clients. Idempotent: every seeded account uses the
 * @wasalni.local domain and is removed and recreated on each run, so the fleet
 * dashboard and both apps always have the same thing to look at.
 */
const PASSWORD = process.env.SEED_PASSWORD || 'Wasalni!2026';

const ROUTES = [
  {
    code: 'R1',
    name: 'خط الجامعة',
    direction: 'outbound' as const,
    color: '#E8833A',
    stations: [
      { name: 'البوابة الرئيسية', lat: 26.5591, lng: 31.6948 },
      { name: 'كلية الهندسة', lat: 26.5563, lng: 31.6912 },
      { name: 'ميدان الجزيرة', lat: 26.5518, lng: 31.7002 },
      { name: 'محطة الدقي', lat: 26.5471, lng: 31.7051 },
      { name: 'مدينة نصر', lat: 26.5428, lng: 31.7104 },
    ],
  },
  {
    code: 'R2',
    name: 'خط المستشفى الجامعي',
    direction: 'inbound' as const,
    color: '#2F4B7C',
    stations: [
      { name: 'المدينة الجامعية', lat: 26.5627, lng: 31.6895 },
      { name: 'كلية العلوم', lat: 26.5578, lng: 31.6969 },
      { name: 'المستشفى الجامعي', lat: 26.5496, lng: 31.7032 },
    ],
  },
];

const DRIVERS = [
  { name: 'أحمد محمد علي', email: 'driver1@wasalni.local', phone: '01000000001', plate: 'أ ب ج 1234', model: 'تويوتا كوستر', color: 'أبيض', capacity: 14, approved: true },
  { name: 'كريم نبيل', email: 'driver2@wasalni.local', phone: '01000000002', plate: 'د ه و 5678', model: 'مرسيدس سبرنتر', color: 'فضي', capacity: 20, approved: true },
  { name: 'حسام الدين', email: 'driver3@wasalni.local', phone: '01000000003', plate: 'ز ح ط 9012', model: 'هيونداي H1', color: 'أزرق', capacity: 12, approved: false },
];

const PASSENGERS = [
  { name: 'سارة محمود', email: 'sara@wasalni.local', phone: '01000000011' },
  { name: 'محمد خالد', email: 'mohamed@wasalni.local', phone: '01000000012' },
  { name: 'دنيا علي', email: 'donia@wasalni.local', phone: '01000000013' },
  { name: 'عمر حسن', email: 'omar@wasalni.local', phone: '01000000014' },
];

export async function seedDatabase() {
  await runMigrations();
  const hash = await hashPassword(PASSWORD);

  await tx(async (c) => {
    await c.query(`delete from wasalni.users where email like '%@wasalni.local'`);
    await c.query(`delete from wasalni.vehicles where plate_number in ('أ ب ج 1234','د ه و 5678','ز ح ط 9012')`);
    await c.query(`delete from wasalni.bus_routes where code in ('R1','R2')`);
  });

  const admin = await one<any>(
    `insert into wasalni.users (role, full_name, email, phone, password_hash, email_verified_at)
     values ('admin','إدارة الأسطول','admin@wasalni.local','01000000000',$1, now()) returning id`,
    [hash],
  );

  const routeIds: string[] = [];
  const stationIds: Record<string, string> = {};
  for (const r of ROUTES) {
    const route = await one<any>(
      `insert into wasalni.bus_routes (code, name, direction, color) values ($1,$2,$3,$4) returning id`,
      [r.code, r.name, r.direction, r.color],
    );
    routeIds.push(route!.id);
    let seq = 1;
    for (const s of r.stations) {
      const st = await one<any>(
        `insert into wasalni.stations (route_id, name, lat, lng, sequence) values ($1,$2,$3,$4,$5) returning id`,
        [route!.id, s.name, s.lat, s.lng, seq++],
      );
      stationIds[`${r.code}:${s.name}`] = st!.id;
    }
  }

  const driverIds: string[] = [];
  for (const d of DRIVERS) {
    const user = await one<any>(
      `insert into wasalni.users (role, full_name, email, phone, password_hash, email_verified_at)
       values ('driver',$1,$2,$3,$4, now()) returning id`,
      [d.name, d.email, d.phone, hash],
    );
    driverIds.push(user!.id);
    const vehicle = await one<any>(
      `insert into wasalni.vehicles (driver_id, plate_number, model, color, capacity) values ($1,$2,$3,$4,$5) returning id`,
      [user!.id, d.plate, d.model, d.color, d.capacity],
    );
    await q(
      `insert into wasalni.driver_profiles (user_id, vehicle_id, is_online, current_lat, current_lng, heading, location_updated_at, total_trips, rating)
       values ($1,$2,$3,$4,$5,$6, now(), $7, $8)`,
      [user!.id, vehicle!.id, d.approved, 26.5563 + Math.random() * 0.01, 31.6912 + Math.random() * 0.01, 45, d.approved ? 42 : 0, d.approved ? 4.8 : 5.0],
    );
    await q(
      `insert into wasalni.driver_applications
        (driver_id, national_id_front_url, national_id_back_url, license_front_url, license_back_url, photo_url, status, reviewed_at, reviewed_by, rejection_reason)
       values ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10)`,
      [
        user!.id,
        'https://placehold.co/800x500?text=ID+Front',
        'https://placehold.co/800x500?text=ID+Back',
        'https://placehold.co/800x500?text=License+Front',
        'https://placehold.co/800x500?text=License+Back',
        'https://placehold.co/400x400?text=Photo',
        d.approved ? 'approved' : 'pending',
        d.approved ? new Date().toISOString() : null,
        d.approved ? admin!.id : null,
        null,
      ],
    );
  }

  const passengerIds: string[] = [];
  for (const p of PASSENGERS) {
    const user = await one<any>(
      `insert into wasalni.users (role, full_name, email, phone, password_hash, email_verified_at)
       values ('passenger',$1,$2,$3,$4, now()) returning id`,
      [p.name, p.email, p.phone, hash],
    );
    passengerIds.push(user!.id);
  }

  // One live trip for the first driver, on R1.
  const liveTrip = await one<any>(
    `insert into wasalni.trips (route_id, driver_id, vehicle_id, status, seats_total, started_at)
     values ($1,$2,(select vehicle_id from wasalni.driver_profiles where user_id = $2),'active',14, now() - interval '20 minutes')
     returning id`,
    [routeIds[0], driverIds[0]],
  );

  // Two requests waiting for a driver: the cards on the driver home.
  const pending1 = await one<any>(
    `insert into wasalni.ride_requests
       (passenger_id, pickup_station_id, pickup_label, passengers_count, fare, distance_km, eta_minutes, status, expires_at)
     values ($1,$2,$3,1,12.5,3.1,11,'pending', now() + interval '45 seconds') returning id`,
    [passengerIds[0], stationIds['R1:كلية الهندسة'], 'كلية الهندسة'],
  );
  await one<any>(
    `insert into wasalni.ride_requests
       (passenger_id, pickup_station_id, pickup_label, passengers_count, fare, distance_km, eta_minutes, status, expires_at)
     values ($1,$2,$3,2,20.0,4.4,15,'pending', now() + interval '45 seconds') returning id`,
    [passengerIds[1], stationIds['R2:كلية العلوم'], 'كلية العلوم'],
  );

  // One accepted request on the live trip, plus a finished ride in the history.
  await q(
    `insert into wasalni.ride_requests
       (passenger_id, driver_id, trip_id, pickup_station_id, pickup_label, passengers_count, fare, distance_km, eta_minutes, status, expires_at, responded_at, boarded_at)
     values ($1,$2,$3,$4,$5,1,10.0,2.2,8,'accepted', now(), now() - interval '12 minutes', now() - interval '9 minutes')`,
    [passengerIds[2], driverIds[0], liveTrip!.id, stationIds['R1:البوابة الرئيسية'], 'البوابة الرئيسية'],
  );
  await q(`update wasalni.trips set seats_taken = 1 where id = $1`, [liveTrip!.id]);

  const pastTrip = await one<any>(
    `insert into wasalni.trips (route_id, driver_id, vehicle_id, status, seats_total, seats_taken, started_at, ended_at)
     values ($1,$2,(select vehicle_id from wasalni.driver_profiles where user_id = $2),'completed',14,3, now() - interval '1 day', now() - interval '23 hours')
     returning id`,
    [routeIds[0], driverIds[0]],
  );
  for (const [i, pid] of [passengerIds[0], passengerIds[1], passengerIds[3]].entries()) {
    await q(
      `insert into wasalni.ride_requests
         (passenger_id, driver_id, trip_id, pickup_station_id, pickup_label, passengers_count, fare, distance_km, eta_minutes, status, expires_at, responded_at, boarded_at, created_at)
       values ($1,$2,$3,$4,$5,1,9.5,2.0,7,'completed', now() - interval '1 day', now() - interval '1 day', now() - interval '1 day', now() - interval '1 day')`,
      [pid, driverIds[0], pastTrip!.id, stationIds['R1:كلية الهندسة'], 'كلية الهندسة'],
    );
  }

  // Chat between the first driver and the accepted passenger.
  const thread = await one<any>(
    `insert into wasalni.chat_threads (driver_id, passenger_id, ride_request_id, last_message_at)
     values ($1,$2,$3, now()) returning id`,
    [driverIds[0], passengerIds[2], pending1!.id],
  );
  await q(
    `insert into wasalni.chat_messages (thread_id, sender_id, body, sent_at) values
      ($1,$2,'أنا عند البوابة، مستنيك', now() - interval '8 minutes'),
      ($1,$3,'تمام، جاي في الطريق', now() - interval '7 minutes')`,
    [thread!.id, driverIds[0], passengerIds[2]],
  );

  for (const d of driverIds.slice(0, 2)) {
    await q(
      `insert into wasalni.notifications (user_id, type, title, body, data)
       values ($1,'ride_request','طلب رحلة جديد','سارة محمود من كلية الهندسة - راكب واحد', jsonb_build_object('ride_request_id', $2::text))`,
      [d, pending1!.id],
    );
  }
  await q(
    `insert into wasalni.notifications (user_id, type, title, body) values
      ($1,'welcome','أهلاً بيك في وصلني','حسابك جاهز. اطلب أول رحلة من الخريطة.'),
      ($1,'ride_accepted','تم قبول الرحلة','أحمد محمد علي في الطريق إليك.')`,
    [passengerIds[0]],
  );

  const counts = await one<any>(`
    select (select count(*) from wasalni.users)::int as users,
           (select count(*) from wasalni.bus_routes)::int as routes,
           (select count(*) from wasalni.stations)::int as stations,
           (select count(*) from wasalni.trips)::int as trips,
           (select count(*) from wasalni.ride_requests)::int as requests
  `);
  console.log('[seed] done', JSON.stringify(counts));
  console.log(`[seed] admin: admin@wasalni.local / ${PASSWORD}`);
  console.log(`[seed] driver: driver1@wasalni.local / ${PASSWORD}`);
  console.log(`[seed] passenger: sara@wasalni.local / ${PASSWORD}`);
}

if (require.main === module) {
  seedDatabase()
    .then(() => pool.end())
    .then(() => process.exit(0))
    .catch((err) => {
      console.error('[seed] failed:', err.message);
      process.exit(1);
    });
}
