// Fills wasalni.bus_routes.shape with the real road geometry through the route's
// stations, using OSRM's public router. Run: node scripts/build-route-shapes.mjs
import { readFileSync } from "node:fs";
import pg from "pg";

const env = Object.fromEntries(
  readFileSync(new URL("../.env", import.meta.url), "utf8")
    .split("\n")
    .filter((l) => l.includes("=") && !l.trim().startsWith("#"))
    .map((l) => [l.slice(0, l.indexOf("=")).trim(), l.slice(l.indexOf("=") + 1).trim()]),
);
const client = new pg.Client({
  connectionString: env.DATABASE_URL,
  ssl: env.DATABASE_SSL === "false" ? false : { rejectUnauthorized: false },
});
await client.connect();
await client.query("alter table wasalni.bus_routes add column if not exists shape jsonb");

const routes = (await client.query("select id, code, name from wasalni.bus_routes order by code")).rows;
for (const route of routes) {
  const stations = (
    await client.query(
      "select name, lat, lng from wasalni.stations where route_id = $1 and lat is not null and lng is not null order by sequence",
      [route.id],
    )
  ).rows;
  if (stations.length < 2) {
    console.log(`${route.code}: skipped, ${stations.length} station(s) with coordinates`);
    continue;
  }
  const path = stations.map((s) => `${Number(s.lng)},${Number(s.lat)}`).join(";");
  const url = `https://router.project-osrm.org/route/v1/driving/${path}?overview=full&geometries=geojson&steps=false`;
  const response = await fetch(url);
  const body = await response.json();
  if (body.code !== "Ok" || !body.routes?.length) {
    console.log(`${route.code}: OSRM said ${body.code}`);
    continue;
  }
  const shape = body.routes[0].geometry.coordinates.map(([lng, lat]) => [Number(lat.toFixed(6)), Number(lng.toFixed(6))]);
  await client.query("update wasalni.bus_routes set shape = $1::jsonb where id = $2", [JSON.stringify(shape), route.id]);
  console.log(`${route.code}: ${stations.length} stations -> ${shape.length} shape points, ${(body.routes[0].distance / 1000).toFixed(2)} km of road`);
}
await client.end();
