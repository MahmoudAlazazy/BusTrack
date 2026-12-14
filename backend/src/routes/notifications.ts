import { z } from 'zod';
import { route } from '../http';
import { q, one } from '../db';
import { notFound } from '../util';
import { list, pagination } from '../util';

function dto(row: any) {
  return {
    id: row.id,
    type: row.type,
    title: row.title,
    body: row.body,
    data: row.data ?? {},
    unread: row.read_at === null,
    read_at: row.read_at ? new Date(row.read_at).toISOString() : null,
    created_at: new Date(row.created_at).toISOString(),
  };
}

route({
  method: 'get',
  path: '/api/notifications',
  tag: 'Notifications',
  summary: 'My notifications (all or unread)',
  auth: 'any',
  query: z.object({ filter: z.enum(['all', 'unread']).default('all'), page: z.string().optional(), limit: z.string().optional() }),
  handler: async ({ user, query }) => {
    const { page, limit, offset } = pagination(query);
    const unreadOnly = query.filter === 'unread';
    const rows = await q<any>(
      `select * from wasalni.notifications
        where user_id = $1 ${unreadOnly ? 'and read_at is null' : ''}
        order by created_at desc limit $2 offset $3`,
      [user!.id, limit, offset],
    );
    const total = await one<{ count: string }>(
      `select count(*)::text as count from wasalni.notifications where user_id = $1 ${unreadOnly ? 'and read_at is null' : ''}`,
      [user!.id],
    );
    const unread = await one<{ count: string }>(
      `select count(*)::text as count from wasalni.notifications where user_id = $1 and read_at is null`,
      [user!.id],
    );
    return { ...list(rows.map(dto), Number(total?.count ?? 0), page, limit), unread_count: Number(unread?.count ?? 0) };
  },
});

route({
  method: 'get',
  path: '/api/notifications/unread-count',
  tag: 'Notifications',
  summary: 'Badge count for the bell',
  auth: 'any',
  handler: async ({ user }) => {
    const row = await one<{ count: string }>(`select count(*)::text as count from wasalni.notifications where user_id = $1 and read_at is null`, [user!.id]);
    return { unread_count: Number(row?.count ?? 0) };
  },
});

route({
  method: 'post',
  path: '/api/notifications/:id/read',
  tag: 'Notifications',
  summary: 'Mark one notification read',
  auth: 'any',
  params: z.object({ id: z.string().uuid() }),
  handler: async ({ user, params }) => {
    const row = await one<any>(
      `update wasalni.notifications set read_at = now() where id = $1 and user_id = $2 returning *`,
      [params.id, user!.id],
    );
    if (!row) throw notFound('الإشعار غير موجود');
    return dto(row);
  },
});

route({
  method: 'post',
  path: '/api/notifications/read-all',
  tag: 'Notifications',
  summary: 'Mark every notification read',
  auth: 'any',
  handler: async ({ user }) => {
    const rows = await q(`update wasalni.notifications set read_at = now() where user_id = $1 and read_at is null returning id`, [user!.id]);
    return { marked_read: rows.length };
  },
});
