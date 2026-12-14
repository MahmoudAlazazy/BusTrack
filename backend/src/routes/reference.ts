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
    return {
      id: r.id,
      code: r.code,
      name: r.name,
      direction: r.direction,
      color: r.color,
      is_active: r.is_active,
      stations: stations.map(stationDto),
    };
  },
});
