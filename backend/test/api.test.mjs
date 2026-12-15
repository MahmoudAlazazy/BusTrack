import { test, before, after } from 'node:test';
import assert from 'node:assert/strict';
import { spawn, execFileSync } from 'node:child_process';
import path from 'node:path';
import net from 'node:net';
import fs from 'node:fs';

const ROOT = path.resolve(import.meta.dirname, '..');
const DB_PORT = Number(process.env.TEST_DB_PORT || 5434);

process.env.DATABASE_URL = `postgresql://postgres@127.0.0.1:${DB_PORT}/postgres`;
process.env.DATABASE_SSL = 'false';
process.env.JWT_SECRET = 'test-secret-1234567890-abcdefghijklmnop';
process.env.RUN_MIGRATIONS = 'true';
process.env.PUBLIC_BASE_URL = 'http://127.0.0.1:8099';
process.env.REQUIRE_EMAIL_VERIFICATION = 'false';
process.env.UPLOADS_DIR = '/tmp/wasalni-test-uploads';

let db, server, base;

function waitForPort(port, tries = 40) {
  return new Promise((resolve, reject) => {
    const attempt = (n) => {
      const socket = net.connect(port, '127.0.0.1');
      socket.once('connect', () => {
        socket.destroy();
        resolve();
      });
      socket.once('error', () => {
        socket.destroy();
        if (n <= 0) reject(new Error(`port ${port} never opened`));
        else setTimeout(() => attempt(n - 1), 250);
      });
    };
    attempt(tries);
  });
}

async function api(method, route, { token, body, raw } = {}) {
  const res = await fetch(`${base}/api/v1${route}`, {
    method,
    headers: {
      ...(body && !raw ? { 'content-type': 'application/json' } : {}),
      ...(token ? { authorization: `Bearer ${token}` } : {}),
    },
    body: raw ? body : body ? JSON.stringify(body) : undefined,
  });
  const text = await res.text();
  let json = null;
  try {
    json = text ? JSON.parse(text) : null;
  } catch {
    json = { raw: text };
  }
  return { status: res.status, body: json };
}

async function login(email, password = 'Wasalni!2026') {
  const res = await api('POST', '/auth/login', { body: { email, password } });
  assert.equal(res.status, 200, `login ${email}: ${JSON.stringify(res.body)}`);
  return res.body.data.access_token;
}

before(async () => {
  // Every run starts from an empty database, so the tests never depend on what
  // a previous run left behind.
  fs.rmSync(`/tmp/pglite-test-${DB_PORT}`, { recursive: true, force: true });
  db = spawn('node', ['scripts/dev-db.mjs'], {
    cwd: ROOT,
    env: { ...process.env, PGLITE_PORT: String(DB_PORT), PGLITE_DIR: `/tmp/pglite-test-${DB_PORT}` },
    stdio: 'ignore',
  });
  await waitForPort(DB_PORT);
  execFileSync('node', ['dist/migrate.js'], { cwd: ROOT, env: process.env, stdio: 'ignore' });
  execFileSync('node', ['dist/seed.js'], { cwd: ROOT, env: process.env, stdio: 'ignore' });
  const { createApp } = await import('../dist/app.js');
  const app = createApp();
  await new Promise((resolve) => {
    server = app.listen(0, '127.0.0.1', resolve);
  });
  base = `http://127.0.0.1:${server.address().port}`;
});

after(async () => {
  if (server) await new Promise((r) => server.close(r));
  if (db) db.kill('SIGKILL');
  const { pool } = await import('../dist/db.js');
  await pool.end().catch(() => {});
});

test('health and the OpenAPI document', async () => {
  const health = await fetch(`${base}/healthz`).then((r) => r.json());
  assert.equal(health.status, 'ok');
  const spec = await fetch(`${base}/openapi.json`).then((r) => r.json());
  assert.equal(spec.openapi, '3.0.3');
  assert.ok(Object.keys(spec.paths).length >= 60, `expected >=60 paths, got ${Object.keys(spec.paths).length}`);
  assert.ok(spec.paths['/api/v1/driver/requests/{id}/accept']);
  const docs = await fetch(`${base}/docs`);
  assert.equal(docs.status, 200);
  assert.match(await docs.text(), /SwaggerUIBundle/);
});

test('register a passenger, then sign in', async () => {
  const email = `newpassenger${Date.now()}@example.com`;
  const created = await api('POST', '/auth/register', {
    body: { role: 'passenger', full_name: 'راكب جديد', email, phone: `0109${Date.now().toString().slice(-7)}`, password: 'Passenger!2026' },
  });
  assert.equal(created.status, 200, JSON.stringify(created.body));
  assert.ok(created.body.data.access_token);
  assert.equal(created.body.data.user.role, 'passenger');
  const me = await api('GET', '/auth/me', { token: created.body.data.access_token });
  assert.equal(me.body.data.user.email, email);
});

test('register a driver: the account starts pending approval', async () => {
  const email = `newdriver${Date.now()}@example.com`;
  const created = await api('POST', '/auth/register', {
    body: { role: 'driver', full_name: 'سائق جديد', email, phone: `0119${Date.now().toString().slice(-7)}`, password: 'Driver!2026' },
  });
  assert.equal(created.status, 200, JSON.stringify(created.body));
  assert.equal(created.body.data.user.driver_status, 'pending');
  const blocked = await api('GET', '/driver/home', { token: created.body.data.access_token });
  assert.equal(blocked.status, 403);
  assert.equal(blocked.body.error.code, 'driver_not_approved');
});

test('duplicate email is refused with a clear code', async () => {
  const res = await api('POST', '/auth/register', {
    body: { role: 'passenger', full_name: 'مكرر', email: 'sara@wasalni.local', phone: '01099999999', password: 'Whatever!2026' },
  });
  assert.equal(res.status, 409);
  assert.equal(res.body.error.code, 'email_taken');
});

test('password reset: forgot, code, new password, old one dead', async () => {
  const forgot = await api('POST', '/auth/forgot-password', { body: { email: 'donia@wasalni.local' } });
  assert.equal(forgot.status, 200);
  const code = forgot.body.data.dev_code;
  assert.match(String(code), /^\d{6}$/);
  const reset = await api('POST', '/auth/reset-password', { body: { email: 'donia@wasalni.local', code, new_password: 'NewPass!2026' } });
  assert.equal(reset.status, 200, JSON.stringify(reset.body));
  const oldLogin = await api('POST', '/auth/login', { body: { email: 'donia@wasalni.local', password: 'Wasalni!2026' } });
  assert.equal(oldLogin.status, 401);
  const newLogin = await api('POST', '/auth/login', { body: { email: 'donia@wasalni.local', password: 'NewPass!2026' } });
  assert.equal(newLogin.status, 200);
  const back = await api('POST', '/auth/change-password', {
    token: newLogin.body.data.access_token,
    body: { current_password: 'NewPass!2026', new_password: 'Wasalni!2026' },
  });
  assert.equal(back.status, 200);
});

test('role guards: each surface refuses the other roles', async () => {
  const passenger = await login('sara@wasalni.local');
  const driver = await login('driver1@wasalni.local');
  const admin = await login('admin@wasalni.local');
  assert.equal((await api('GET', '/driver/home', { token: passenger })).status, 403);
  assert.equal((await api('GET', '/admin/overview', { token: driver })).status, 403);
  assert.equal((await api('GET', '/passenger/home', { token: admin })).status, 403);
  assert.equal((await api('GET', '/auth/me')).status, 401);
  assert.equal((await api('GET', '/auth/me', { token: 'not-a-token' })).status, 401);
});

test('the whole ride: passenger asks, driver accepts, seats move, passenger sees it', async () => {
  const passenger = await login('omar@wasalni.local');
  const driver = await login('driver2@wasalni.local');
  const routes = await api('GET', '/routes');
  const station = routes.body.data.items[0].stations[2];
  assert.ok(station.id);

  const created = await api('POST', '/passenger/requests', {
    token: passenger,
    body: { pickup_station_id: station.id, passengers_count: 2 },
  });
  assert.equal(created.status, 200, JSON.stringify(created.body));
  const requestId = created.body.data.request.id;
  assert.equal(created.body.data.request.status, 'pending');
  assert.ok(created.body.data.request.fare > 0);
  assert.ok(created.body.data.request.expires_in_seconds > 0);
  assert.ok(created.body.data.notified_drivers >= 1);

  const second = await api('POST', '/passenger/requests', { token: passenger, body: { pickup_station_id: station.id } });
  assert.equal(second.status, 409, 'a second open request is refused');
  assert.equal(second.body.error.code, 'request_already_open');

  const pending = await api('GET', '/driver/requests?status=pending', { token: driver });
  assert.ok(pending.body.data.items.some((r) => r.id === requestId));

  const accepted = await api('POST', `/driver/requests/${requestId}/accept`, { token: driver });
  assert.equal(accepted.status, 200, JSON.stringify(accepted.body));
  assert.equal(accepted.body.data.request.status, 'accepted');
  assert.equal(accepted.body.data.trip.status, 'active');
  assert.ok(accepted.body.data.trip.seats_available >= 0);

  const home = await api('GET', '/passenger/home', { token: passenger });
  assert.equal(home.body.data.active_request.status, 'accepted');
  assert.equal(home.body.data.active_request.driver.full_name, 'كريم نبيل');

  const thread = await api('POST', '/threads', { token: passenger, body: { other_user_id: accepted.body.data.trip.driver.id } });
  assert.equal(thread.status, 200);
  const threadId = thread.body.data.id;
  const sent = await api('POST', `/threads/${threadId}/messages`, { token: passenger, body: { body: 'أنا عند المحطة' } });
  assert.equal(sent.status, 200);
  assert.equal(sent.body.data.mine, true);
  const messages = await api('GET', `/threads/${threadId}/messages`, { token: driver });
  assert.ok(messages.body.data.items.some((m) => m.body === 'أنا عند المحطة'));

  const manifest = await api('GET', `/driver/trips/${accepted.body.data.trip.id}/passengers`, { token: driver });
  assert.ok(manifest.body.data.items.some((r) => r.id === requestId));
  const boarded = await api('POST', `/driver/trips/${accepted.body.data.trip.id}/passengers/${requestId}/board`, { token: driver });
  assert.equal(boarded.status, 200);
  assert.ok(boarded.body.data.request.boarded_at);

  const notifications = await api('GET', '/notifications?filter=unread', { token: passenger });
  assert.ok(notifications.body.data.unread_count >= 1);

  const completed = await api('POST', `/driver/trips/${accepted.body.data.trip.id}/complete`, { token: driver });
  assert.equal(completed.status, 200);
  assert.equal(completed.body.data.completed_requests, 1);
  const history = await api('GET', '/passenger/history', { token: passenger });
  assert.ok(history.body.data.items.some((r) => r.id === requestId && r.status === 'completed'));
});

test('a request nobody answers expires instead of hanging', async () => {
  const passenger = await login('omar@wasalni.local');
  const routes = await api('GET', '/routes');
  const station = routes.body.data.items[1].stations[0];
  const created = await api('POST', '/passenger/requests', { token: passenger, body: { pickup_station_id: station.id } });
  assert.equal(created.status, 200, JSON.stringify(created.body));
  const requestId = created.body.data.request.id;
  const { pool } = await import('../dist/db.js');
  await pool.query(`update wasalni.ride_requests set expires_at = now() - interval '1 minute' where id = $1`, [requestId]);
  const listed = await api('GET', '/passenger/requests?status=expired', { token: passenger });
  assert.ok(listed.body.data.items.some((r) => r.id === requestId));
});

test('admin approves a pending driver, and then that driver can drive', async () => {
  const admin = await login('admin@wasalni.local');
  const pending = await api('GET', '/admin/driver-applications?status=pending', { token: admin });
  assert.ok(pending.body.data.items.length >= 1);
  const application = pending.body.data.items[0];
  const approved = await api('POST', `/admin/driver-applications/${application.id}/approve`, { token: admin });
  assert.equal(approved.status, 200, JSON.stringify(approved.body));
  assert.equal(approved.body.data.status, 'approved');
  const driverToken = await login('driver3@wasalni.local');
  const home = await api('GET', '/driver/home', { token: driverToken });
  assert.equal(home.status, 200);
  const online = await api('PATCH', '/driver/status', { token: driverToken, body: { is_online: true } });
  assert.equal(online.body.data.is_online, true);
});

test('suspension is enforced by the server on the next request', async () => {
  const admin = await login('admin@wasalni.local');
  const drivers = await api('GET', '/admin/drivers', { token: admin });
  const target = drivers.body.data.items.find((d) => d.email === 'driver2@wasalni.local');
  const token = await login('driver2@wasalni.local');
  assert.equal((await api('GET', '/driver/home', { token })).status, 200);
  const suspended = await api('POST', `/admin/users/${target.id}/suspend`, { token: admin, body: { reason: 'اختبار' } });
  assert.equal(suspended.status, 200);
  const blocked = await api('GET', '/driver/home', { token });
  // The suspension bumps the token version, so the old token is refused as ended
  // (401) and a fresh sign-in is refused as suspended (403). Both mean blocked.
  assert.ok([401, 403].includes(blocked.status), `expected the old token to be refused, got ${blocked.status}`);
  const relogin = await api('POST', '/auth/login', { body: { email: 'driver2@wasalni.local', password: 'Wasalni!2026' } });
  assert.equal(relogin.status, 403);
  const restored = await api('POST', `/admin/users/${target.id}/activate`, { token: admin });
  assert.equal(restored.status, 200);
  assert.equal((await api('GET', '/driver/home', { token: await login('driver2@wasalni.local') })).status, 200);
});

test('live position flows from the driver to the passenger tracker and the admin map', async () => {
  const driver = await login('driver1@wasalni.local');
  const passenger = await login('sara@wasalni.local');
  const push = await api('POST', '/driver/location', { token: driver, body: { lat: 26.5563, lng: 31.6912, heading: 90, speed_mps: 6 } });
  assert.equal(push.status, 200);
  const trips = await api('GET', '/passenger/trips', { token: passenger });
  const trip = trips.body.data.items[0];
  assert.ok(trip.location, 'the trip carries the driver position');
  assert.equal(trip.location.lat, 26.5563);
  const track = await api('GET', `/passenger/trips/${trip.id}/track`, { token: passenger });
  assert.equal(track.status, 200);
  assert.equal(typeof track.body.data.route.name, 'string', 'the tracker names the route');
  assert.equal(track.body.data.route.id, trip.route.id);
  assert.equal(typeof track.body.data.driver.phone, 'string', 'the tracker carries the driver phone for the call button');
  assert.ok(track.body.data.eta_minutes === null || typeof track.body.data.eta_minutes === 'number');
  const admin = await login('admin@wasalni.local');
  const live = await api('GET', '/admin/fleet/live', { token: admin });
  assert.ok(live.body.data.items.some((b) => b.driver.full_name === 'أحمد محمد علي' && b.position));
});

test('uploads accept a base64 image and return a public url', async () => {
  const passenger = await login('sara@wasalni.local');
  const png = Buffer.from('89504e470d0a1a0a0000000d49484452000000010000000108060000001f15c4890000000a49444154789c6300010000050001', 'hex').toString('base64');
  const res = await api('POST', '/uploads/base64', { token: passenger, body: { filename: 'id.png', mime_type: 'image/png', data_base64: png } });
  assert.equal(res.status, 200, JSON.stringify(res.body));
  assert.match(res.body.data.url, /\/uploads\//);
  const bad = await api('POST', '/uploads/base64', { token: passenger, body: { filename: 'x.exe', mime_type: 'application/x-msdownload', data_base64: png } });
  assert.equal(bad.status, 400);
});

test('validation refuses unknown fields and bad input', async () => {
  const res = await api('POST', '/auth/login', { body: { email: 'sara@wasalni.local', password: 'Wasalni!2026', role: 'admin' } });
  assert.equal(res.status, 400);
  assert.equal(res.body.error.code, 'validation_error');
  const short = await api('POST', '/auth/register', {
    body: { role: 'passenger', full_name: 'قصير', email: 'short@example.com', phone: '01012345678', password: '123' },
  });
  assert.equal(short.status, 400);
});

test('admin creates a route and a station, and the reference endpoint shows them', async () => {
  const admin = await login('admin@wasalni.local');
  const created = await api('POST', '/admin/routes', { token: admin, body: { name: 'خط تجريبي', code: `T${Date.now().toString().slice(-5)}`, color: '#123456' } });
  assert.equal(created.status, 200, JSON.stringify(created.body));
  const routeId = created.body.data.route.id;
  const station = await api('POST', `/admin/routes/${routeId}/stations`, { token: admin, body: { name: 'محطة تجريبية', lat: 26.55, lng: 31.69 } });
  assert.equal(station.status, 200);
  const reference = await api('GET', '/routes');
  const found = reference.body.data.items.find((r) => r.id === routeId);
  assert.ok(found);
  assert.equal(found.stations.length, 1);
  assert.equal(found.stations[0].name, 'محطة تجريبية');
});

test('admin puts a driver on a route with a vehicle, then boards and alights a passenger', async () => {
  const admin = await login('admin@wasalni.local');
  const routes = await api('GET', '/routes', { token: admin });
  const routeId = routes.body.data.items[0].id;
  const vehicles = await api('GET', '/admin/vehicles', { token: admin });
  const vehicle = vehicles.body.data.items[0];
  const drivers = await api('GET', '/admin/drivers', { token: admin });
  let free = drivers.body.data.items.find(
    (d) => d.application_status === 'approved' && d.email !== 'driver1@wasalni.local',
  );
  if (!free) {
    const pending = await api('GET', '/admin/driver-applications?status=pending', { token: admin });
    const application = pending.body.data.items[0];
    assert.ok(application, 'a driver to approve exists');
    await api('POST', `/admin/driver-applications/${application.id}/approve`, { token: admin });
    const refreshed = await api('GET', '/admin/drivers', { token: admin });
    free = refreshed.body.data.items.find((d) => d.email === application.driver.email || d.id === application.driver_id);
  }
  assert.ok(free, 'a second approved driver exists');

  const created = await api('POST', '/admin/trips', {
    token: admin,
    body: { route_id: routeId, driver_id: free.id, vehicle_id: vehicle.id },
  });
  assert.equal(created.status, 200, JSON.stringify(created.body));
  const trip = created.body.data.trip;
  assert.equal(trip.status, 'scheduled');
  assert.equal(trip.seats_total, vehicle.capacity);
  assert.equal(trip.seats_taken, 0);

  const again = await api('POST', '/admin/trips', {
    token: admin,
    body: { route_id: routeId, driver_id: free.id, vehicle_id: vehicle.id },
  });
  assert.equal(again.status, 409);
  assert.equal(again.body.error.code, 'driver_busy');

  const boarded = await api('POST', `/admin/trips/${trip.id}/board`, { token: admin });
  assert.equal(boarded.status, 200);
  assert.equal(boarded.body.data.trip.seats_taken, 1);

  const alighted = await api('POST', `/admin/trips/${trip.id}/alight`, { token: admin });
  assert.equal(alighted.body.data.trip.seats_taken, 0);

  const empty = await api('POST', `/admin/trips/${trip.id}/alight`, { token: admin });
  assert.equal(empty.status, 400);

  const notApproved = await api('POST', '/admin/trips', {
    token: admin,
    body: { route_id: routeId, driver_id: '00000000-0000-4000-8000-000000000000', vehicle_id: vehicle.id },
  });
  assert.equal(notApproved.status, 404);
});

test('saved places: add, list, rename, delete, and they stay mine', async () => {
  const sara = await login('sara@wasalni.local');
  const other = await login('driver1@wasalni.local');
  const created = await api('POST', '/passenger/places', {
    token: sara,
    body: { label: 'الجامعة', address: 'جامعة سوهاج، المدينة الجامعية', lat: 26.5591, lng: 31.6948 },
  });
  assert.equal(created.status, 200, JSON.stringify(created.body));
  const placeId = created.body.data.id;
  assert.equal(created.body.data.label, 'الجامعة');

  const mine = await api('GET', '/passenger/places', { token: sara });
  assert.ok(mine.body.data.items.some((p) => p.id === placeId));

  const renamed = await api('PATCH', `/passenger/places/${placeId}`, { token: sara, body: { label: 'الكلية' } });
  assert.equal(renamed.body.data.label, 'الكلية');
  assert.equal(renamed.body.data.address, 'جامعة سوهاج، المدينة الجامعية');

  const notMine = await api('DELETE', `/passenger/places/${placeId}`, { token: other });
  assert.equal(notMine.status, 403, JSON.stringify(notMine.body));

  const gone = await api('DELETE', `/passenger/places/${placeId}`, { token: sara });
  assert.equal(gone.status, 200, JSON.stringify(gone.body));
  const after = await api('GET', '/passenger/places', { token: sara });
  assert.ok(!after.body.data.items.some((p) => p.id === placeId));
});

test('registration keeps the ID photo and the profile photo', async () => {
  const png = Buffer.from('89504e470d0a1a0a0000000d49484452000000010000000108060000001f15c4890000000a49444154789c6300010000050001', 'hex').toString('base64');
  const anon = await api('POST', '/auth/register', {
    body: { role: 'passenger', full_name: 'مستخدم صورة', email: `photo${Date.now()}@example.com`, phone: `0110${Date.now().toString().slice(-7)}`, password: 'Passenger!2026' },
  });
  assert.equal(anon.status, 200, JSON.stringify(anon.body));
  const token = anon.body.data.access_token;
  const up = await api('POST', '/uploads/base64', { token, body: { filename: 'id.png', mime_type: 'image/png', data_base64: png } });
  assert.equal(up.status, 200, JSON.stringify(up.body));
  const saved = await api('PATCH', '/auth/me', { token, body: { avatar_url: up.body.data.url, id_image_url: up.body.data.url } });
  assert.equal(saved.status, 200, JSON.stringify(saved.body));
  assert.equal(saved.body.data.user.avatar_url, up.body.data.url);
  assert.equal(saved.body.data.user.id_image_url, up.body.data.url);
});

test('tracking carries the current station and the stops left, and rating needs a finished ride', async () => {
  const sara = await login('sara@wasalni.local');
  const trips = await api('GET', '/passenger/trips?status=active', { token: sara });
  assert.equal(trips.status, 200, JSON.stringify(trips.body));
  const trip = trips.body.data.items[0];
  assert.ok(trip, 'an active trip is needed for this check');

  const track = await api('GET', `/passenger/trips/${trip.id}/track`, { token: sara });
  assert.equal(track.status, 200, JSON.stringify(track.body));
  const data = track.body.data;
  assert.ok('current_station' in data, 'tracking names the station the bus is at');
  assert.ok('stops_remaining' in data, 'tracking counts the stops left');
  if (data.current_station !== null) {
    assert.equal(typeof data.current_station.name, 'string');
    assert.equal(typeof data.stops_remaining, 'number');
  }

  const refused = await api('POST', `/passenger/trips/${trip.id}/rating`, { token: sara, body: { stars: 5 } });
  assert.equal(refused.status, 400, JSON.stringify(refused.body));
});

test('the current station advances by itself from the driver GPS, and never goes back', async () => {
  const admin = await login('admin@wasalni.local');
  const sara = await login('sara@wasalni.local');
  const stamp = Date.now();
  const driverEmail = `gpsdriver${stamp}@example.com`;
  const routes = await api('GET', '/routes', { token: sara });
  const route = routes.body.data.items[0];
  const stations = (await api('GET', `/routes/${route.id}`, { token: sara })).body.data.stations
    .filter((s) => s.lat !== null && s.lng !== null);
  assert.ok(stations.length >= 3, 'this route needs at least three placed stations');

  await api('POST', '/auth/register', {
    body: { role: 'driver', full_name: 'سائق التتبع', email: driverEmail, phone: `015${stamp.toString().slice(-8)}`, password: 'Driver!2026' },
  });
  const applications = await api('GET', '/admin/driver-applications?status=pending', { token: admin });
  const application = applications.body.data.items.find((a) => a.driver.email === driverEmail);
  const driver = await login(driverEmail, 'Driver!2026');
  const driverId = (await api('GET', '/auth/me', { token: driver })).body.data.user.id;
  // the operator cannot approve an application without its documents
  const submitted = await api('POST', '/driver/application', {
    token: driver,
    body: {
      national_id_front_url: 'https://example.com/id-front.png',
      national_id_back_url: 'https://example.com/id-back.png',
      license_front_url: 'https://example.com/lic-front.png',
      license_back_url: 'https://example.com/lic-back.png',
      photo_url: 'https://example.com/photo.png',
    },
  });
  assert.equal(submitted.status, 200, JSON.stringify(submitted.body));
  const approvedApplication = await api('POST', `/admin/driver-applications/${application.id}/approve`, { token: admin });
  assert.equal(approvedApplication.status, 200, JSON.stringify(approvedApplication.body));

  const vehicles = await api('GET', '/admin/vehicles', { token: admin });
  const vehicle = vehicles.body.data.items[0];
  const trip = await api('POST', '/admin/trips', {
    token: admin,
    body: { route_id: route.id, driver_id: driverId, vehicle_id: vehicle.id },
  });
  assert.equal(trip.status, 200, JSON.stringify(trip.body));
  const tripId = trip.body.data.id ?? trip.body.data.trip?.id;
  assert.ok(tripId, `trip id: ${JSON.stringify(trip.body.data)}`);
  await api('POST', `/driver/trips/${tripId}/start`, { token: driver });

  const push = async (station) => {
    const res = await api('POST', '/driver/location', {
      token: driver,
      body: { lat: Number(station.lat), lng: Number(station.lng), trip_id: tripId },
    });
    assert.equal(res.status, 200, JSON.stringify(res.body));
    return res.body.data.current_station;
  };
  const track = async () => {
    const res = await api('GET', `/passenger/trips/${tripId}/track`, { token: sara });
    assert.equal(res.status, 200, JSON.stringify(res.body));
    return res.body.data;
  };

  // along the line: the station only ever moves forward and the count only falls
  let previousName = null;
  let previousStops = null;
  for (const station of stations) {
    await push(station);
    const live = await track();
    assert.ok(live.current_station, `a station after pushing ${station.name}`);
    if (previousStops !== null) {
      assert.ok(live.stops_remaining <= previousStops, `stops must not grow (${station.name})`);
    }
    previousName = live.current_station.name;
    previousStops = live.stops_remaining;
  }
  assert.equal(previousStops, 0, 'the last station leaves nothing after it');
  assert.ok(stations.some((station) => station.name === previousName));

  // jitter: the bus wobbles back near the first station it passed
  const before = await track();
  const jitter = await api('POST', '/driver/location', {
    token: driver,
    body: { lat: Number(stations[0].lat) + 0.0002, lng: Number(stations[0].lng) - 0.0002, trip_id: tripId },
  });
  assert.equal(jitter.status, 200);
  const after = await track();
  assert.equal(after.current_station.name, before.current_station.name, 'jitter must not move the station back');
  assert.equal(after.stops_remaining, before.stops_remaining);

  // pushing the same station again changes nothing
  await push(stations[stations.length - 1]);
  const steady = await track();
  assert.equal(steady.current_station.name, after.current_station.name);
  assert.equal(steady.stops_remaining, 0);
});
;

test('the ETA reads the route history first, and says where its number came from', async () => {
  const admin = await login('admin@wasalni.local');
  const sara = await login('sara@wasalni.local');
  const driver = await login('driver1@wasalni.local');
  const driverId = (await api('GET', '/auth/me', { token: driver })).body.data.user.id;
  // An earlier test may have left this driver on a trip.
  const openHome = await api('GET', '/driver/home', { token: driver });
  const openTrip = openHome.body.data.current_trip;
  if (openTrip) await api('POST', `/driver/trips/${openTrip.id}/complete`, { token: driver });
  const routes = await api('GET', '/routes', { token: sara });
  const route = routes.body.data.items[0];
  const stations = (await api('GET', `/routes/${route.id}`, { token: sara })).body.data.stations
    .filter((station) => station.lat !== null && station.lng !== null);
  assert.ok(stations.length >= 2, 'this route needs two placed stations');
  const vehicles = await api('GET', '/admin/vehicles', { token: admin });
  const vehicle = vehicles.body.data.items[0];
  const created = await api('POST', '/admin/trips', {
    token: admin,
    body: { route_id: route.id, driver_id: driverId, vehicle_id: vehicle.id },
  });
  assert.equal(created.status, 200, JSON.stringify(created.body));
  const tripId = created.body.data.id ?? created.body.data.trip?.id;
  await api('POST', `/driver/trips/${tripId}/start`, { token: driver });
  const first = stations[0];
  await api('POST', '/driver/location', {
    token: driver,
    body: { lat: Number(first.lat), lng: Number(first.lng), trip_id: tripId },
  });

  const track = async () => {
    const res = await api('GET', `/passenger/trips/${tripId}/track`, { token: sara });
    assert.equal(res.status, 200, JSON.stringify(res.body));
    return res.body.data;
  };

  // Nothing has been driven on this route yet, so nothing is claimed: the ETA
  // must not invent a history it does not have. Earlier tests in this file do
  // drive trips, so the history is cleared first.
  const { pool } = await import('../dist/db.js');
  await pool.query('delete from wasalni.segment_observations');
  const cold = await track();
  assert.equal(cold.eta_detail.history_samples, 0, 'an empty history stays empty');
  assert.equal(cold.eta_detail.history_factor, null);
  assert.equal(cold.eta_detail.history_samples_to_destination, 0);
  assert.ok(
    ['none', 'live'].includes(cold.eta_detail.factor_source),
    `without history the source is this trip or plain routing, got ${cold.eta_detail.factor_source}`,
  );

  // Three real observations of the stretch ahead at this hour and day type:
  // the road graph expected 2 minutes and it took 3, 3.6 and 4.2.
  const hour = new Date().getHours();
  const dayType = [0, 6].includes(new Date().getDay()) ? 'weekend' : 'weekday';
  for (const actual of [3, 3.6, 4.2]) {
    await pool.query(
      `insert into wasalni.segment_observations
         (route_id, trip_id, from_station_id, to_station_id, hour_of_day, day_type, expected_minutes, actual_minutes)
       values ($1,$2,$3,$4,$5,$6,$7,$8)`,
      [route.id, tripId, stations[0].id, stations[1].id, hour, dayType, 2, actual],
    );
  }

  const learned = await track();
  assert.equal(learned.eta_detail.factor_source, 'history', 'the learned ratio wins once it exists');
  // The stretch the bus still has to drive is the one the ratio is read for.
  assert.equal(learned.eta_detail.history_samples_to_destination, 3);
  assert.ok(
    Math.abs(learned.eta_detail.history_factor_to_destination - 1.8) < 0.05,
    `the ratio is what was driven over what was expected (3+3.6+4.2)/3 / 2 = 1.8, got ${learned.eta_detail.history_factor_to_destination}`,
  );
  assert.equal(
    learned.eta_detail.correction_factor_to_destination,
    learned.eta_detail.history_factor_to_destination,
    'the learned ratio is the factor the destination ETA is scaled by',
  );
});

test('signing out ends the access token itself, not only the refresh token', async () => {
  const signIn = await api('POST', '/auth/login', { body: { email: 'sara@wasalni.local', password: 'Wasalni!2026' } });
  assert.equal(signIn.status, 200);
  const access = signIn.body.data.access_token;
  const refresh = signIn.body.data.refresh_token;

  assert.equal((await api('GET', '/auth/me', { token: access })).status, 200);

  const out = await api('POST', '/auth/logout', { token: access, body: { refresh_token: refresh } });
  assert.equal(out.status, 200, JSON.stringify(out.body));
  assert.equal(out.body.data.session_ended, true);

  const after = await api('GET', '/auth/me', { token: access });
  assert.equal(after.status, 401, 'the access token kept from before sign-out must be refused');
  assert.equal((await api('POST', '/auth/refresh', { body: { refresh_token: refresh } })).status, 401);

  // A fresh sign-in still works, so signing out did not damage the account.
  const again = await api('POST', '/auth/login', { body: { email: 'sara@wasalni.local', password: 'Wasalni!2026' } });
  assert.equal(again.status, 200);
  assert.equal((await api('GET', '/auth/me', { token: again.body.data.access_token })).status, 200);
});

test('a bus can be edited and removed, and removal is refused while a trip is on it', async () => {
  const admin = await login('admin@wasalni.local');

  const created = await api('POST', '/admin/vehicles', {
    token: admin,
    body: { plate_number: `ت س ت ${Date.now().toString().slice(-4)}`, model: 'اختبار', capacity: 12 },
  });
  assert.equal(created.status, 200, JSON.stringify(created.body));
  const id = created.body.data.vehicle.id;

  const patched = await api('PATCH', `/admin/vehicles/${id}`, { token: admin, body: { capacity: 20, color: 'أحمر' } });
  assert.equal(patched.status, 200, JSON.stringify(patched.body));
  assert.equal(patched.body.data.vehicle.capacity, 20);
  assert.equal(patched.body.data.vehicle.color, 'أحمر');
  assert.equal(patched.body.data.vehicle.model, 'اختبار', 'a field that was not sent keeps its value');

  const fleet = await api('GET', '/admin/vehicles', { token: admin });
  const listed = fleet.body.data.items.find((v) => v.id === id);
  assert.equal(listed.capacity, 20);

  const taken = await api('PATCH', `/admin/vehicles/${id}`, { token: admin, body: { plate_number: 'أ ب ج 1234' } });
  assert.equal(taken.status, 409, 'a plate already in the fleet is refused');
  assert.equal(taken.body.error.code, 'plate_taken');

  const removed = await api('DELETE', `/admin/vehicles/${id}`, { token: admin });
  assert.equal(removed.status, 200, JSON.stringify(removed.body));
  assert.equal((await api('DELETE', `/admin/vehicles/${id}`, { token: admin })).status, 404);

  const trips = await api('GET', '/admin/trips', { token: admin });
  const busy = trips.body.data.items.find((t) => ['scheduled', 'active'].includes(t.status) && t.vehicle);
  assert.ok(busy, 'a trip with a bus exists to test the guard');
  const refused = await api('DELETE', `/admin/vehicles/${busy.vehicle.id}`, { token: admin });
  assert.equal(refused.status, 409);
  assert.equal(refused.body.error.code, 'vehicle_in_use');
  assert.equal(refused.body.error.details.trip_id, busy.id);
});

test('a station cannot be deleted while a trip is standing at it or a request is waiting there', async () => {
  const admin = await login('admin@wasalni.local');
  const routes = await api('GET', '/routes', { token: admin });
  const route = routes.body.data.items.find((r) => (r.stations ?? []).length >= 2);
  assert.ok(route, 'a route with stations exists');
  const stations = route.stations;

  // A running trip on the first station: the server has to refuse.
  const trips = await api('GET', '/admin/trips', { token: admin });
  const live = trips.body.data.items.find((t) => ['scheduled', 'active'].includes(t.status) && t.current_station_id);
  assert.ok(live, 'a live trip with a current station exists');
  const refused = await api('DELETE', `/admin/stations/${live.current_station_id}`, { token: admin });
  assert.equal(refused.status, 409);
  assert.equal(refused.body.error.code, 'station_in_use');
  const still = await api('GET', '/routes', { token: admin });
  const stillThere = still.body.data.items.flatMap((r) => r.stations ?? []).find((s) => s.id === live.current_station_id);
  assert.ok(stillThere, 'the refused station is still there');

  // An unused station still goes.
  const added = await api('POST', `/admin/routes/${route.id}/stations`, {
    token: admin,
    body: { name: 'محطة للحذف', lat: 26.6, lng: 31.7 },
  });
  assert.equal(added.status, 200, JSON.stringify(added.body));
  const removed = await api('DELETE', `/admin/stations/${added.body.data.station.id}`, { token: admin });
  assert.equal(removed.status, 200);
});

test('repeated wrong passwords are stopped, and a good one still gets in', async () => {
  const attempts = [];
  for (let i = 0; i < 11; i++) {
    const r = await api('POST', '/auth/login', { body: { email: 'nobody@wasalni.local', password: `wrong-${i}` } });
    attempts.push(r.status);
  }
  assert.ok(attempts.includes(429), `the eleventh attempt is refused: ${attempts.join(',')}`);
  assert.equal(attempts[0], 401);
  // A real account is untouched by somebody else's failures.
  assert.equal((await api('POST', '/auth/login', { body: { email: 'sara@wasalni.local', password: 'Wasalni!2026' } })).status, 200);
});

test('the API sets the browser headers and refuses an unknown origin', async () => {
  const res = await fetch(`${base}/api/v1/routes`, { headers: { origin: 'https://evil.example' } });
  assert.equal(res.status, 200);
  assert.equal(res.headers.get('x-content-type-options'), 'nosniff');
  assert.equal(res.headers.get('x-frame-options'), 'DENY');
  assert.match(res.headers.get('content-security-policy') ?? '', /frame-ancestors 'none'/);
  assert.equal(res.headers.get('access-control-allow-origin'), null, 'an unlisted origin gets no CORS grant');
});

test('an account that never used the service can be removed, and one with history cannot', async () => {
  const admin = await login('admin@wasalni.local');
  const email = `cleanup-${Date.now()}@example.com`;
  const created = await api('POST', '/auth/register', {
    body: { role: 'passenger', full_name: 'حساب للتنظيف', email, phone: `010${String(Date.now()).slice(-8)}`, password: 'Wasalni!2026' },
  });
  assert.equal(created.status, 200, JSON.stringify(created.body));
  const id = created.body.data.user.id;

  const removed = await api('DELETE', `/admin/users/${id}`, { token: admin });
  assert.equal(removed.status, 200, JSON.stringify(removed.body));
  const list = await api('GET', '/admin/passengers?q=cleanup-', { token: admin });
  const found = (list.body.data.items ?? []).find((u) => u.id === id);
  assert.equal(found, undefined, 'the account is gone from the passenger list');

  const sara = await api('GET', '/admin/passengers?q=sara@wasalni.local', { token: admin });
  const saraRow = (sara.body.data.items ?? [])[0];
  assert.ok(saraRow, 'sara is listed');
  const refused = await api('DELETE', `/admin/users/${saraRow.id}`, { token: admin });
  assert.equal(refused.status, 409);
  assert.equal(refused.body.error.code, 'account_in_use');
});

test('an empty chat thread can be removed, one with messages cannot, and repeats collapse', async () => {
  const admin = await login('admin@wasalni.local');
  const sara = await login('sara@wasalni.local');
  const driver = await login('driver1@wasalni.local');

  const threads = await api('GET', '/threads', { token: driver });
  const withMessages = (threads.body.data.items ?? []).find((t) => t.last_message);
  assert.ok(withMessages, 'a thread with messages exists');
  const refused = await api('DELETE', `/admin/threads/${withMessages.id}`, { token: admin });
  assert.equal(refused.status, 409);
  assert.equal(refused.body.error.code, 'thread_has_messages');

  // Post three identical messages, then tidy: two go, one stays.
  for (let i = 0; i < 3; i++) {
    const posted = await api('POST', `/threads/${withMessages.id}/messages`, { token: driver, body: { body: 'اختبار التكرار' } });
    assert.equal(posted.status, 200, JSON.stringify(posted.body));
  }
  const tidied = await api('POST', `/admin/threads/${withMessages.id}/tidy`, { token: admin });
  assert.equal(tidied.status, 200, JSON.stringify(tidied.body));
  assert.equal(tidied.body.data.removed, 2, 'the second and third copies are removed');
  const after = await api('GET', `/threads/${withMessages.id}/messages`, { token: driver });
  const copies = (after.body.data.items ?? []).filter((m) => m.body === 'اختبار التكرار');
  assert.equal(copies.length, 1, 'one copy of the repeated message is left');
});
