import { z } from 'zod';
import { route } from '../http';
import { one, q } from '../db';
import { forbidden, notFound } from '../util';
import { list, pagination } from '../util';
import { notify } from '../domain';

function messageDto(row: any, meId: string) {
  return {
    id: row.id,
    thread_id: row.thread_id,
    sender_id: row.sender_id,
    body: row.body,
    mine: row.sender_id === meId,
    sent_at: new Date(row.sent_at).toISOString(),
    read_at: row.read_at ? new Date(row.read_at).toISOString() : null,
  };
}

async function loadThread(id: string, meId: string) {
  const row = await one<any>(`select * from wasalni.chat_threads where id = $1`, [id]);
  if (!row) throw notFound('المحادثة غير موجودة');
  if (row.driver_id !== meId && row.passenger_id !== meId) throw forbidden('المحادثة دي مش بتاعتك');
  return row;
}

route({
  method: 'get',
  path: '/api/threads',
  tag: 'Chat',
  summary: 'My chat threads, newest first',
  auth: 'any',
  handler: async ({ user }) => {
    const rows = await q<any>(
      `select t.*,
              d.full_name as driver_name, d.avatar_url as driver_avatar,
              p.full_name as passenger_name, p.avatar_url as passenger_avatar,
              (select body from wasalni.chat_messages m where m.thread_id = t.id order by sent_at desc limit 1) as last_message,
              (select count(*)::int from wasalni.chat_messages m where m.thread_id = t.id and m.sender_id <> $1 and m.read_at is null) as unread
         from wasalni.chat_threads t
         join wasalni.users d on d.id = t.driver_id
         join wasalni.users p on p.id = t.passenger_id
        where t.driver_id = $1 or t.passenger_id = $1
        order by coalesce(t.last_message_at, t.created_at) desc`,
      [user!.id],
    );
    return {
      items: rows.map((r) => {
        const other = r.driver_id === user!.id
          ? { id: r.passenger_id, full_name: r.passenger_name, avatar_url: r.passenger_avatar ?? null, role: 'passenger' }
          : { id: r.driver_id, full_name: r.driver_name, avatar_url: r.driver_avatar ?? null, role: 'driver' };
        return {
          id: r.id,
          ride_request_id: r.ride_request_id,
          other,
          last_message: r.last_message ?? null,
          unread: Number(r.unread ?? 0),
          last_message_at: r.last_message_at ? new Date(r.last_message_at).toISOString() : null,
          created_at: new Date(r.created_at).toISOString(),
        };
      }),
    };
  },
});

route({
  method: 'post',
  path: '/api/threads',
  tag: 'Chat',
  summary: 'Open (or reuse) a thread with a driver or a passenger',
  description: 'A passenger opens a thread with the driver of an accepted request; a driver opens one with a passenger. One thread per pair.',
  auth: 'any',
  body: z.object({ other_user_id: z.string().uuid(), ride_request_id: z.string().uuid().optional() }),
  handler: async ({ user, body }) => {
    const other = await one<any>(`select id, role, full_name from wasalni.users where id = $1`, [body.other_user_id]);
    if (!other) throw notFound('المستخدم غير موجود');
    if (user!.role === 'admin' || other.role === 'admin') throw forbidden('محادثات الأدمن مش من هنا');
    const driverId = user!.role === 'driver' ? user!.id : other.id;
    const passengerId = user!.role === 'driver' ? other.id : user!.id;
    if (user!.role === 'passenger' && other.role !== 'driver') throw forbidden('الراكب يفتح محادثة مع سائق فقط');
    if (user!.role === 'driver' && other.role !== 'passenger') throw forbidden('السائق يفتح محادثة مع راكب فقط');

    const existing = await one<any>(
      `select * from wasalni.chat_threads where driver_id = $1 and passenger_id = $2`,
      [driverId, passengerId],
    );
    if (existing) return { id: existing.id, created: false };
    const row = await one<any>(
      `insert into wasalni.chat_threads (driver_id, passenger_id, ride_request_id) values ($1,$2,$3) returning id`,
      [driverId, passengerId, body.ride_request_id ?? null],
    );
    return { id: row!.id, created: true };
  },
});

route({
  method: 'get',
  path: '/api/threads/:id/messages',
  tag: 'Chat',
  summary: 'Messages in a thread',
  auth: 'any',
  params: z.object({ id: z.string().uuid() }),
  query: z.object({ page: z.string().optional(), limit: z.string().optional() }),
  handler: async ({ user, params, query }) => {
    await loadThread(params.id, user!.id);
    const { page, limit, offset } = pagination(query);
    const rows = await q<any>(
      `select * from wasalni.chat_messages where thread_id = $1 order by sent_at desc limit $2 offset $3`,
      [params.id, limit, offset],
    );
    const total = await one<{ count: string }>(`select count(*)::text as count from wasalni.chat_messages where thread_id = $1`, [params.id]);
    return list(rows.reverse().map((r) => messageDto(r, user!.id)), Number(total?.count ?? 0), page, limit);
  },
});

route({
  method: 'post',
  path: '/api/threads/:id/messages',
  tag: 'Chat',
  summary: 'Send a message',
  auth: 'any',
  params: z.object({ id: z.string().uuid() }),
  body: z.object({ body: z.string().trim().min(1).max(2000) }),
  handler: async ({ user, params, body }) => {
    const thread = await loadThread(params.id, user!.id);
    const row = await one<any>(
      `insert into wasalni.chat_messages (thread_id, sender_id, body) values ($1,$2,$3) returning *`,
      [params.id, user!.id, body.body],
    );
    await q(`update wasalni.chat_threads set last_message_at = now() where id = $1`, [params.id]);
    const otherId = thread.driver_id === user!.id ? thread.passenger_id : thread.driver_id;
    await notify(otherId, {
      type: 'chat_message',
      title: user!.full_name ?? 'رسالة جديدة',
      body: body.body.slice(0, 120),
      data: { thread_id: params.id },
    });
    return messageDto(row, user!.id);
  },
});

route({
  method: 'post',
  path: '/api/threads/:id/read',
  tag: 'Chat',
  summary: 'Mark the other side’s messages read',
  auth: 'any',
  params: z.object({ id: z.string().uuid() }),
  handler: async ({ user, params }) => {
    await loadThread(params.id, user!.id);
    const rows = await q(
      `update wasalni.chat_messages set read_at = now()
        where thread_id = $1 and sender_id <> $2 and read_at is null returning id`,
      [params.id, user!.id],
    );
    return { marked_read: rows.length };
  },
});
