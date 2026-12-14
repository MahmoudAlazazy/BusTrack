#!/usr/bin/env bash
set -u
cd "$(dirname "$0")/.."
./node_modules/.bin/tsc -p tsconfig.json || exit 1
node pgsrv.mjs > /tmp/pgsrv.log 2>&1 &
DB=$!
for i in $(seq 1 20); do
  if psql "postgresql://postgres@127.0.0.1:5433/postgres" -tc "select 1" >/dev/null 2>&1; then break; fi
  sleep 1
done
echo "== SEED =="
node dist/seed.js 2>&1 | tail -5
echo "== API =="
node dist/index.js > /tmp/api.log 2>&1 &
API=$!
for i in $(seq 1 25); do
  if curl -sf http://127.0.0.1:8099/healthz >/dev/null 2>&1; then break; fi
  sleep 1
done
curl -s http://127.0.0.1:8099/healthz; echo
echo "== OPENAPI =="
curl -s http://127.0.0.1:8099/openapi.json | jq -r '.paths | length'
echo "== DRIVER LOGIN =="
LOGIN=$(curl -s -X POST http://127.0.0.1:8099/api/v1/auth/login -H 'Content-Type: application/json' -d '{"email":"driver1@wasalni.local","password":"Wasalni!2026"}')
echo "$LOGIN" | jq -c '{role:.data.user.role, driver_status:.data.user.driver_status, has_token:(.data.access_token|length>20)}'
TOK=$(echo "$LOGIN" | jq -r '.data.access_token')
echo "== DRIVER HOME =="
curl -s http://127.0.0.1:8099/api/v1/driver/home -H "Authorization: Bearer $TOK" | jq -c '{is_online:.data.is_online, incoming:(.data.incoming_requests|length), trip:(.data.current_trip.status // "none"), today:.data.today}'
echo "== PASSENGER LOGIN + REQUEST =="
PLOG=$(curl -s -X POST http://127.0.0.1:8099/api/v1/auth/login -H 'Content-Type: application/json' -d '{"email":"omar@wasalni.local","password":"Wasalni!2026"}')
PTOK=$(echo "$PLOG" | jq -r '.data.access_token')
STATION=$(curl -s http://127.0.0.1:8099/api/v1/routes | jq -r '.data.items[0].stations[1].id')
curl -s -X POST http://127.0.0.1:8099/api/v1/passenger/requests -H "Authorization: Bearer $PTOK" -H 'Content-Type: application/json' -d "{\"pickup_station_id\":\"$STATION\",\"passengers_count\":1}" | jq -c '{status:.data.request.status, fare:.data.request.fare, expires:.data.request.expires_in_seconds, notified:.data.notified_drivers}'
REQ=$(curl -s "http://127.0.0.1:8099/api/v1/driver/requests?status=pending" -H "Authorization: Bearer $TOK" | jq -r '.data.items[0].id')
echo "== DRIVER ACCEPT =="
curl -s -X POST "http://127.0.0.1:8099/api/v1/driver/requests/$REQ/accept" -H "Authorization: Bearer $TOK" | jq -c '{status:.data.request.status, trip:.data.trip.status, seats_left:.data.trip.seats_available}'
echo "== PASSENGER SEES IT =="
curl -s http://127.0.0.1:8099/api/v1/passenger/home -H "Authorization: Bearer $PTOK" | jq -c '{active:.data.active_request.status, driver:.data.active_request.driver.full_name, buses:(.data.buses|length)}'
echo "== ADMIN =="
ALOG=$(curl -s -X POST http://127.0.0.1:8099/api/v1/auth/login -H 'Content-Type: application/json' -d '{"email":"admin@wasalni.local","password":"Wasalni!2026"}')
ATOK=$(echo "$ALOG" | jq -r '.data.access_token')
curl -s http://127.0.0.1:8099/api/v1/admin/overview -H "Authorization: Bearer $ATOK" | jq -c '.data.counts'
curl -s "http://127.0.0.1:8099/api/v1/admin/driver-applications?status=pending" -H "Authorization: Bearer $ATOK" | jq -c '[.data.items[] | {name:.driver.full_name, status:.status}]'
echo "== ROLE GUARD =="
curl -s -o /dev/null -w 'passenger->driver surface: %{http_code}\n' http://127.0.0.1:8099/api/v1/driver/home -H "Authorization: Bearer $PTOK"
curl -s -o /dev/null -w 'driver->admin surface: %{http_code}\n' http://127.0.0.1:8099/api/v1/admin/overview -H "Authorization: Bearer $TOK"
echo "== ERRORS IN LOG =="
grep -i "\[error\]" /tmp/api.log | head -5
kill $API 2>/dev/null
kill $DB 2>/dev/null
echo "== DONE =="
