import { z } from 'zod';
import { route } from '../http';
import { one, q } from '../db';
import { forbidden, notFound } from '../util';
import { list, pagination } from '../util';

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

async function myThread(userId: string) {
  return one<any>(`select * from wasalni.support_threads where user_id = $1`, [userId]);
}

/// Opens the caller's support thread on first use.
async function openThread(userId: string) {
  const existing = await myThread(userId);
  if (existing) {
    if (existing.status === 'closed') {
      await q(`update wasalni.support_threads set status = 'open' where id = $1`, [existing.id]);
    }
    return existing;
  }
  return one<any>(`insert into wasalni.support_threads (user_id) values ($1) returning *`, [userId]);
}

route({
  method: 'get',
  path: '/api/support',
  tag: 'Support',
  summary: 'My conversation with the fleet operator',
  auth: 'any',
  handler: async ({ user }) => {
    const thread = await myThread(user!.id);
    if (!thread) return { thread: null, messages: [] };
    const rows = await q<any>(
      `select * from wasalni.support_messages where thread_id = $1 order by sent_at`,
      [thread.id],
    );
    return {
      thread: {
        id: thread.id,
        status: thread.status,
        last_message_at: thread.last_message_at ? new Date(thread.last_message_at).toISOString() : null,
      },
      messages: rows.map((row) => messageDto(row, user!.id)),
    };
  },
});

route({
  method: 'post',
  path: '/api/support/messages',
  tag: 'Support',
  summary: 'Send a message to the fleet operator',
  auth: 'any',
  body: z.object({ body: z.string().trim().min(1).max(2000) }),
  handler: async ({ user, body }) => {
    if (user!.role === 'admin') throw forbidden('الأدمن بيرد من شاشة الدعم في الداشبورد');
    const thread = await openThread(user!.id);
    const row = await one<any>(
      `insert into wasalni.support_messages (thread_id, sender_id, body) values ($1,$2,$3) returning *`,
      [thread!.id, user!.id, body.body],
    );
    await q(`update wasalni.support_threads set last_message_at = now(), status = 'open' where id = $1`, [thread!.id]);
    return messageDto(row, user!.id);
  },
});

route({
  method: 'post',
  path: '/api/support/read',
  tag: 'Support',
  summary: 'Mark the operator’s replies read',
  auth: 'any',
  handler: async ({ user }) => {
    const thread = await myThread(user!.id);
    if (!thread) return { marked_read: 0 };
    const rows = await q(
      `update wasalni.support_messages set read_at = now()
        where thread_id = $1 and sender_id <> $2 and read_at is null returning id`,
      [thread.id, user!.id],
    );
    return { marked_read: rows.length };
  },
});

route({
  method: 'get',
  path: '/api/admin/support',
  tag: 'Admin',
  summary: 'Support conversations, newest first',
  auth: 'admin',
  query: z.object({ status: z.enum(['open', 'closed', 'all']).default('all') }),
  handler: async ({ query }) => {
    const where = query.status === 'all' ? '' : `where t.status = '${query.status === 'open' ? 'open' : 'closed'}'`;
    const rows = await q<any>(
      `select t.*, u.full_name as user_name, u.role as user_role, u.phone as user_phone,
              (select body from wasalni.support_messages m where m.thread_id = t.id order by sent_at desc limit 1) as last_message,
              (select count(*)::int from wasalni.support_messages m where m.thread_id = t.id and m.sender_id = t.user_id and m.read_at is null) as unread
         from wasalni.support_threads t
         join wasalni.users u on u.id = t.user_id
         ${where}
        order by coalesce(t.last_message_at, t.created_at) desc`,
    );
    return {
      items: rows.map((r) => ({
        id: r.id,
        status: r.status,
        user: { id: r.user_id, full_name: r.user_name, role: r.user_role, phone: r.user_phone },
        last_message: r.last_message ?? null,
        unread: Number(r.unread ?? 0),
        last_message_at: r.last_message_at ? new Date(r.last_message_at).toISOString() : null,
        created_at: new Date(r.created_at).toISOString(),
      })),
    };
  },
});

route({
  method: 'get',
  path: '/api/admin/support/:id/messages',
  tag: 'Admin',
  summary: 'One support conversation',
  auth: 'admin',
  params: z.object({ id: z.string().uuid() }),
  query: z.object({ page: z.string().optional(), limit: z.string().optional() }),
  handler: async ({ user, params, query }) => {
    const thread = await one<any>(`select * from wasalni.support_threads where id = $1`, [params.id]);
    if (!thread) throw notFound('المحادثة غير موجودة');
    const { page, limit, offset } = pagination(query);
    const rows = await q<any>(
      `select * from wasalni.support_messages where thread_id = $1 order by sent_at desc limit $2 offset $3`,
      [params.id, limit, offset],
    );
    const total = await one<{ count: string }>(
      `select count(*)::text as count from wasalni.support_messages where thread_id = $1`,
      [params.id],
    );
    await q(
      `update wasalni.support_messages set read_at = now()
        where thread_id = $1 and sender_id <> $2 and read_at is null`,
      [params.id, user!.id],
    );
    return list(rows.reverse().map((row) => messageDto(row, user!.id)), Number(total?.count ?? 0), page, limit);
  },
});

route({
  method: 'post',
  path: '/api/admin/support/:id/messages',
  tag: 'Admin',
  summary: 'Answer a support conversation',
  auth: 'admin',
  params: z.object({ id: z.string().uuid() }),
  body: z.object({ body: z.string().trim().min(1).max(2000) }),
  handler: async ({ user, params, body }) => {
    const thread = await one<any>(`select * from wasalni.support_threads where id = $1`, [params.id]);
    if (!thread) throw notFound('المحادثة غير موجودة');
    const row = await one<any>(
      `insert into wasalni.support_messages (thread_id, sender_id, body) values ($1,$2,$3) returning *`,
      [params.id, user!.id, body.body],
    );
    await q(`update wasalni.support_threads set last_message_at = now() where id = $1`, [params.id]);
    return messageDto(row, user!.id);
  },
});

route({
  method: 'post',
  path: '/api/admin/support/:id/close',
  tag: 'Admin',
  summary: 'Close a support conversation',
  auth: 'admin',
  params: z.object({ id: z.string().uuid() }),
  handler: async ({ params }) => {
    const row = await one<any>(
      `update wasalni.support_threads set status = 'closed' where id = $1 returning id, status`,
      [params.id],
    );
    if (!row) throw notFound('المحادثة غير موجودة');
    return row;
  },
});
