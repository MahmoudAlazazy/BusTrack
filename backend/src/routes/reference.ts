import { z } from 'zod';
import { route } from '../http';
import { q } from '../db';
import { notFound } from '../util';

function stationDto(row: any) {
  return { id: row.id, route_id: row.route_id, name: row.name, lat: row.lat === null ? null : Number(row.lat), lng: row.lng === null ? null : Number(row.lng), sequence: Number(row.sequence) };
}

route({
  method: 'get',
  path: '/api/routes',
  tag: 'Reference',
  summary: 'Bus routes with their stations, in order',
  auth: 'public',
  query: z.object({ active_only: z.enum(['true', 'false']).optional() }),
  handler: async ({ query }) => {
    const onlyActive = query.active_only !== 'false';
    const routes = await q<any>(
      `select * from wasalni.bus_routes ${onlyActive ? 'where is_active' : ''} order by name`,
    );
    const stations = await q<any>(`select * from wasalni.stations order by route_id, sequence`);
    return {
      items: routes.map((r) => ({
        id: r.id,
        code: r.code,
        name: r.name,
        direction: r.direction,
        color: r.color,
        is_active: r.is_active,
        stations: stations.filter((s) => s.route_id === r.id).map(stationDto),
      })),
    };
  },
});

route({
  method: 'get',
  path: '/api/routes/:id',
  tag: 'Reference',
  summary: 'One route with its stations',
  auth: 'public',
  params: z.object({ id: z.string().uuid() }),
  handler: async ({ params }) => {
    const row = await q<any>(`select * from wasalni.bus_routes where id = $1`, [params.id]);
    if (!row.length) throw notFound('الخط غير موجود');
    const stations = await q<any>(`select * from wasalni.stations where route_id = $1 order by sequence`, [params.id]);
    const r = row[0];
    const shape = await routeShape(r, stations);
    return {
      id: r.id,
      code: r.code,
      name: r.name,
      direction: r.direction,
      color: r.color,
      is_active: r.is_active,
      shape,
      stations: stations.map(stationDto),
    };
  },
});

/// The road-following line for a route, as [[lat, lng], ...].
///
/// It is computed once per route from the stations and then kept, so the app
/// draws the real road instead of straight lines between stops. When the router
/// cannot be reached the route is still returned, with a null shape, and the app
/// falls back to joining the stops.
async function routeShape(route: any, stations: any[]): Promise<number[][] | null> {
  if (Array.isArray(route.shape) && route.shape.length > 1) return route.shape as number[][];
  const points = stations.filter((s) => s.lat !== null && s.lng !== null);
  if (points.length < 2) return null;
  const path = points.map((s) => `${Number(s.lng)},${Number(s.lat)}`).join(';');
  const url = `https://router.project-osrm.org/route/v1/driving/${path}?overview=full&geometries=geojson&steps=false`;
  try {
    const response = await fetch(url, { signal: AbortSignal.timeout(8000) });
    const body: any = await response.json();
    const coordinates = body?.routes?.[0]?.geometry?.coordinates;
    if (body?.code !== 'Ok' || !Array.isArray(coordinates)) return null;
    const shape = coordinates.map(([lng, lat]: [number, number]) => [Number(lat.toFixed(6)), Number(lng.toFixed(6))]);
    await q(`update wasalni.bus_routes set shape = $1::jsonb where id = $2`, [JSON.stringify(shape), route.id]);
    return shape;
  } catch {
    return null;
  }
}
