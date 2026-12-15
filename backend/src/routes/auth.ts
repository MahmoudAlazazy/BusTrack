import { z } from 'zod';
import { route } from '../http';
import { one, q, tx } from '../db';
import { env, isProd } from '../env';
import { ApiError, addMinutes, badRequest, conflict, notFound, randomCode, sha256, unauthorized } from '../util';
import {
  AuthUser,
  hashPassword,
  issueTokens,
  publicUser,
  revokeAllForUser,
  revokeRefreshToken,
  revokeSessionById,
  rotateRefreshToken,
  sessionIdFromToken,
  verifyPassword,
} from '../auth';
import { notify } from '../domain';
import { CODE_LIMIT, LOGIN_LIMIT, checkLimit, clearLimit, recordFailure } from '../ratelimit';

const emailSchema = z.string().trim().toLowerCase().email();
const passwordSchema = z.string().min(8, 'كلمة المرور ٨ حروف على الأقل').max(72);
const phoneSchema = z.string().trim().regex(/^0?1[0-9]{9}$/, 'رقم هاتف مصري غير صحيح');

async function findUserByEmail(email: string) {
  return one<any>(`select * from wasalni.users where lower(email) = $1`, [email]);
}

async function createCode(userId: string, email: string, purpose: 'verify_email' | 'reset_password'): Promise<string> {
  const code = randomCode(6);
  const ttl = purpose === 'verify_email' ? env.verificationCodeTtlMinutes : env.passwordResetTtlMinutes;
  await q(
    `insert into wasalni.verification_codes (user_id, email, purpose, code_hash, expires_at) values ($1,$2,$3,$4,$5)`,
    [userId, email, purpose, sha256(code), addMinutes(ttl).toISOString()],
  );
  // No mail sender is connected yet, so the code goes to the server log. The
  // response carries it only outside production, which keeps a deployed
  // instance from handing out reset codes.
  console.log(`[code] ${purpose} for ${email}: ${code}`);
  return code;
}

async function consumeCode(email: string, purpose: 'verify_email' | 'reset_password', code: string): Promise<void> {
  const limitKey = `${purpose}:${email}`;
  checkLimit('code', limitKey, CODE_LIMIT);
  const row = await one<any>(
    `select id, expires_at, consumed_at, attempts from wasalni.verification_codes
      where lower(email) = $1 and purpose = $2 and code_hash = $3
      order by created_at desc limit 1`,
    [email, purpose, sha256(code)],
  );
  if (!row) {
    // A wrong guess counts against the email, so a six-digit code cannot be
    // walked through by hand.
    recordFailure('code', limitKey, CODE_LIMIT);
    throw badRequest('رمز التحقق غير صحيح');
  }
  if (row.consumed_at) throw badRequest('الرمز مستخدم بالفعل، اطلب رمز جديد');
  if (new Date(row.expires_at).getTime() < Date.now()) throw badRequest('انتهت صلاحية الرمز، اطلب رمز جديد');
  await q(`update wasalni.verification_codes set consumed_at = now() where id = $1`, [row.id]);
  clearLimit('code', limitKey);
}

async function tokensFor(user: AuthUser, userAgent?: string) {
  const tokens = await issueTokens(user, userAgent);
  return { user: publicUser(user), ...tokens };
}

route({
  method: 'post',
  path: '/api/auth/register',
  tag: 'Auth',
  summary: 'Create a passenger or driver account',
  description:
    'Passengers are usable immediately. A driver account is created with a pending application: the driver uploads the national ID, the licence and a photo, then the fleet operator approves it. With REQUIRE_EMAIL_VERIFICATION=false (the default) the response already carries a token pair; otherwise the account waits for the emailed code.',
  auth: 'public',
  body: z.object({
    role: z.enum(['passenger', 'driver']),
    full_name: z.string().trim().min(3).max(120),
    email: emailSchema,
    phone: phoneSchema,
    password: passwordSchema,
    avatar_url: z.string().trim().url().max(500).optional(),
    id_image_url: z.string().trim().url().max(500).optional(),
  }),
  handler: async ({ body, req }) => {
    const existing = await findUserByEmail(body.email);
    if (existing) throw conflict('البريد الإلكتروني مسجل بالفعل', 'email_taken');
    const phoneTaken = await one(`select 1 from wasalni.users where phone = $1`, [body.phone]);
    if (phoneTaken) throw conflict('رقم الهاتف مسجل بالفعل', 'phone_taken');

    const hash = await hashPassword(body.password);
    const user = await tx(async (c) => {
      const inserted = await c.query(
        `insert into wasalni.users (role, full_name, email, phone, password_hash, email_verified_at, avatar_url, id_image_url)
         values ($1,$2,$3,$4,$5,$6,$7,$8) returning *`,
        [
          body.role,
          body.full_name,
          body.email,
          body.phone,
          hash,
          env.requireEmailVerification ? null : new Date().toISOString(),
          body.avatar_url ?? null,
          body.id_image_url ?? null,
        ],
      );
      const row = inserted.rows[0];
      if (body.role === 'driver') {
        await c.query(`insert into wasalni.driver_profiles (user_id) values ($1)`, [row.id]);
        await c.query(
          `insert into wasalni.driver_applications (driver_id, status, submitted_at) values ($1, 'pending', now())`,
          [row.id],
        );
      }
      return row;
    });

    await notify(user.id, {
      type: 'welcome',
      title: 'أهلاً بيك في وصلني',
      body:
        body.role === 'driver'
          ? 'ارفع صورة البطاقة ورخصة القيادة وصورتك، وهنراجع طلبك ونفعّل حسابك.'
          : 'حسابك جاهز. اطلب أول رحلة من الخريطة.',
    });

    let devCode: string | undefined;
    if (env.requireEmailVerification) devCode = await createCode(user.id, body.email, 'verify_email');

    const authUser: AuthUser = {
      id: user.id,
      email: user.email,
      role: user.role,
      status: user.status,
      full_name: user.full_name,
      phone: user.phone,
      avatar_url: user.avatar_url,
      driver_status: body.role === 'driver' ? 'pending' : null,
      token_version: Number(user.token_version ?? 0),
    };

    if (env.requireEmailVerification) {
      return {
        user: publicUser(authUser),
        email_verification_required: true,
        ...(isProd ? {} : { dev_code: devCode }),
      };
    }
    return tokensFor(authUser, req.headers['user-agent'] as string | undefined);
  },
});

route({
  method: 'post',
  path: '/api/auth/verify-email',
  tag: 'Auth',
  summary: 'Confirm the email with the 6-digit code',
  auth: 'public',
  body: z.object({ email: emailSchema, code: z.string().trim().regex(/^\d{6}$/, 'الرمز ٦ أرقام') }),
  handler: async ({ body, req }) => {
    const user = await findUserByEmail(body.email);
    if (!user) throw notFound('لا يوجد حساب بالبريد ده');
    await consumeCode(body.email, 'verify_email', body.code);
    await q(`update wasalni.users set email_verified_at = now(), updated_at = now() where id = $1`, [user.id]);
    const fresh = await one<any>(`select * from wasalni.users where id = $1`, [user.id]);
    return tokensFor(
      {
        id: fresh.id,
        email: fresh.email,
        role: fresh.role,
        status: fresh.status,
        full_name: fresh.full_name,
        phone: fresh.phone,
        avatar_url: fresh.avatar_url,
        driver_status: fresh.role === 'driver' ? 'pending' : null,
        token_version: Number(fresh.token_version ?? 0),
      },
      req.headers['user-agent'] as string | undefined,
    );
  },
});

route({
  method: 'post',
  path: '/api/auth/resend-code',
  tag: 'Auth',
  summary: 'Send a new verification or reset code',
  auth: 'public',
  body: z.object({ email: emailSchema, purpose: z.enum(['verify_email', 'reset_password']).default('verify_email') }),
  handler: async ({ body }) => {
    const user = await findUserByEmail(body.email);
    if (!user) throw notFound('لا يوجد حساب بالبريد ده');
    const code = await createCode(user.id, body.email, body.purpose);
    return { sent: true, email_masked: body.email.replace(/^(..).*(@.*)$/, '$1***$2'), ...(isProd ? {} : { dev_code: code }) };
  },
});

route({
  method: 'post',
  path: '/api/auth/login',
  tag: 'Auth',
  summary: 'Sign in and get a token pair',
  auth: 'public',
  body: z.object({ email: emailSchema, password: z.string().min(1) }),
  handler: async ({ body, req }) => {
    // Keyed by the address being guessed at, not by IP: behind the proxy the
    // client IP varies between connections, which let a script walk past the
    // brake. A locked address is the cost, and the window is fifteen minutes.
    const attemptKey = body.email;
    // Ten wrong passwords inside fifteen minutes is the brake; a correct one
    // clears the count so a mistyped password does not haunt the next sign-in.
    checkLimit('login', attemptKey, LOGIN_LIMIT);
    const user = await findUserByEmail(body.email);
    if (!user) {
      recordFailure('login', attemptKey, LOGIN_LIMIT);
      throw unauthorized('البريد أو كلمة المرور غير صحيحة');
    }
    const ok = await verifyPassword(body.password, user.password_hash);
    if (!ok) {
      recordFailure('login', attemptKey, LOGIN_LIMIT);
      throw unauthorized('البريد أو كلمة المرور غير صحيحة');
    }
    clearLimit('login', attemptKey);
    if (user.status === 'suspended') {
      throw new ApiError(403, 'account_suspended', 'هذا الحساب موقوف. تواصل مع إدارة الأسطول.');
    }
    if (env.requireEmailVerification && !user.email_verified_at) {
      const code = await createCode(user.id, user.email, 'verify_email');
      throw new ApiError(403, 'email_not_verified', 'لازم تأكد بريدك الأول. بعتلك رمز جديد.', isProd ? {} : { dev_code: code });
    }
    const application = user.role === 'driver'
      ? await one<any>(`select status from wasalni.driver_applications where driver_id = $1`, [user.id])
      : null;
    return tokensFor(
      {
        id: user.id,
        email: user.email,
        role: user.role,
        status: user.status,
        full_name: user.full_name,
        phone: user.phone,
        avatar_url: user.avatar_url,
        driver_status: user.role === 'driver' ? application?.status ?? 'none' : null,
        token_version: Number(user.token_version ?? 0),
      },
      req.headers['user-agent'] as string | undefined,
    );
  },
});

route({
  method: 'post',
  path: '/api/auth/refresh',
  tag: 'Auth',
  summary: 'Exchange a refresh token for a new pair',
  auth: 'public',
  body: z.object({ refresh_token: z.string().min(10) }),
  handler: async ({ body, req }) => {
    const { tokens, user } = await rotateRefreshToken(body.refresh_token, req.headers['user-agent'] as string | undefined);
    return { user: publicUser(user), ...tokens };
  },
});

route({
  method: 'post',
  path: '/api/auth/logout',
  tag: 'Auth',
  summary: 'Sign out: the refresh token and the access token both stop working',
  description:
    'Send the access token in the Authorization header and the refresh token in the body. The session behind them is revoked, so the access token is refused on the next request instead of living out its remaining minutes. The call still works when the access token has already expired, as long as the refresh token is sent.',
  auth: 'public',
  allowStaleToken: true,
  body: z.object({ refresh_token: z.string().min(10).optional() }),
  handler: async ({ body, req }) => {
    const header = String(req.headers['authorization'] || '');
    const match = /^Bearer\s+(.+)$/i.exec(header.trim());
    const sessionId = match ? sessionIdFromToken(match[1]) : null;
    if (sessionId) await revokeSessionById(sessionId);
    if (body.refresh_token) await revokeRefreshToken(body.refresh_token);
    return { logged_out: true, session_ended: Boolean(sessionId) };
  },
});

route({
  method: 'post',
  path: '/api/auth/forgot-password',
  tag: 'Auth',
  summary: 'Start a password reset',
  auth: 'public',
  body: z.object({ email: emailSchema }),
  handler: async ({ body }) => {
    const user = await findUserByEmail(body.email);
    // Same answer either way, so this endpoint cannot be used to find accounts.
    if (!user) return { sent: true };
    const code = await createCode(user.id, body.email, 'reset_password');
    return { sent: true, ...(isProd ? {} : { dev_code: code }) };
  },
});

route({
  method: 'post',
  path: '/api/auth/reset-password',
  tag: 'Auth',
  summary: 'Set a new password with the reset code',
  auth: 'public',
  body: z.object({ email: emailSchema, code: z.string().trim().regex(/^\d{6}$/), new_password: passwordSchema }),
  handler: async ({ body }) => {
    const user = await findUserByEmail(body.email);
    if (!user) throw badRequest('رمز التحقق غير صحيح');
    await consumeCode(body.email, 'reset_password', body.code);
    const hash = await hashPassword(body.new_password);
    await q(`update wasalni.users set password_hash = $2, updated_at = now() where id = $1`, [user.id, hash]);
    await revokeAllForUser(user.id);
    await notify(user.id, { type: 'password_changed', title: 'كلمة المرور اتغيرت', body: 'لو مش انت اللي عملت كده، كلّم إدارة الأسطول.' });
    return { reset: true };
  },
});

route({
  method: 'get',
  path: '/api/auth/me',
  tag: 'Auth',
  summary: 'The signed-in account',
  auth: 'any',
  handler: async ({ user }) => ({ user: publicUser(user!) }),
});

route({
  method: 'patch',
  path: '/api/auth/me',
  tag: 'Auth',
  summary: 'Update my profile fields',
  auth: 'any',
  body: z.object({
    full_name: z.string().trim().min(3).max(120).optional(),
    phone: phoneSchema.optional(),
    avatar_url: z.string().trim().url().max(500).optional(),
    id_image_url: z.string().trim().url().max(500).optional(),
    locale: z.enum(['ar', 'en']).optional(),
    dark_mode: z.boolean().optional(),
  }),
  handler: async ({ user, body }) => {
    if (body.phone) {
      const taken = await one(`select 1 from wasalni.users where phone = $1 and id <> $2`, [body.phone, user!.id]);
      if (taken) throw conflict('رقم الهاتف مسجل بالفعل', 'phone_taken');
    }
    const row = await one<any>(
      `update wasalni.users set
         full_name = coalesce($2, full_name),
         phone = coalesce($3, phone),
         avatar_url = coalesce($4, avatar_url),
         locale = coalesce($5, locale),
         dark_mode = coalesce($6, dark_mode),
         id_image_url = coalesce($7, id_image_url),
         updated_at = now()
       where id = $1 returning *`,
      [
        user!.id,
        body.full_name ?? null,
        body.phone ?? null,
        body.avatar_url ?? null,
        body.locale ?? null,
        body.dark_mode ?? null,
        body.id_image_url ?? null,
      ],
    );
    return {
      user: {
        ...publicUser(user!),
        full_name: row.full_name,
        phone: row.phone,
        avatar_url: row.avatar_url,
        id_image_url: row.id_image_url ?? null,
        locale: row.locale,
        dark_mode: row.dark_mode,
      },
    };
  },
});

route({
  method: 'post',
  path: '/api/auth/change-password',
  tag: 'Auth',
  summary: 'Change my password (ends other sessions)',
  auth: 'any',
  body: z.object({ current_password: z.string().min(1), new_password: passwordSchema }),
  handler: async ({ user, body }) => {
    const row = await one<any>(`select password_hash from wasalni.users where id = $1`, [user!.id]);
    const ok = await verifyPassword(body.current_password, row?.password_hash);
    if (!ok) throw badRequest('كلمة المرور الحالية غير صحيحة');
    const hash = await hashPassword(body.new_password);
    await q(`update wasalni.users set password_hash = $2, updated_at = now() where id = $1`, [user!.id, hash]);
    await revokeAllForUser(user!.id);
    return { changed: true };
  },
});
