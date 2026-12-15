import bcrypt from 'bcryptjs';
import jwt from 'jsonwebtoken';
import { env } from './env';
import { one, q } from './db';
import { ApiError, addDays, randomToken, sha256, unauthorized } from './util';

export type Role = 'passenger' | 'driver' | 'admin';

export interface AuthUser {
  id: string;
  email: string;
  role: Role;
  status: string;
  full_name: string | null;
  phone: string | null;
  avatar_url: string | null;
  /** pending | approved | rejected | none (passengers have no application). */
  driver_status: string | null;
  token_version: number;
}

export async function hashPassword(plain: string): Promise<string> {
  return bcrypt.hash(plain, 10);
}
export async function verifyPassword(plain: string, hash: string | null | undefined): Promise<boolean> {
  if (!hash) return false;
  return bcrypt.compare(plain, hash);
}

/**
 * `sid` is the id of the refresh token row this access token was issued with.
 * It is what makes signing out immediate: the row is revoked, and every access
 * token carrying that id stops working on its next request instead of living
 * out its remaining minutes.
 */
export function signAccessToken(
  user: { id: string; role: Role; email: string; token_version?: number },
  sessionId?: string,
): string {
  return jwt.sign(
    {
      sub: user.id,
      role: user.role,
      email: user.email,
      typ: 'access',
      tv: user.token_version ?? 0,
      ...(sessionId ? { sid: sessionId } : {}),
      iss: 'wasalni-api',
    },
    env.jwtSecret,
    { expiresIn: env.accessTokenTtl, algorithm: 'HS256' },
  );
}

const UUID_RE = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

/** True when the session behind this access token is still open. */
export async function sessionIsOpen(sessionId: string, userId: string): Promise<boolean> {
  if (!UUID_RE.test(sessionId)) return false;
  const row = await one<{ revoked_at: string | null; expires_at: string }>(
    `select revoked_at, expires_at from wasalni.refresh_tokens where id = $1 and user_id = $2`,
    [sessionId, userId],
  );
  if (!row) return false;
  if (row.revoked_at) return false;
  return new Date(row.expires_at).getTime() > Date.now();
}

/** End one session: its refresh token and every access token issued with it. */
export async function revokeSessionById(sessionId: string): Promise<void> {
  if (!UUID_RE.test(sessionId)) return;
  await q(`update wasalni.refresh_tokens set revoked_at = now() where id = $1 and revoked_at is null`, [sessionId]);
}

/** The session id inside a bearer token, when it carries one. */
export function sessionIdFromToken(rawToken: string): string | null {
  try {
    const payload: any = jwt.verify(rawToken, env.jwtSecret);
    return typeof payload?.sid === 'string' && UUID_RE.test(payload.sid) ? payload.sid : null;
  } catch {
    return null;
  }
}

export interface TokenPair {
  access_token: string;
  refresh_token: string;
  token_type: 'Bearer';
  expires_in: number;
  refresh_expires_in: number;
}

export async function issueTokens(
  user: { id: string; role: Role; email: string; token_version?: number },
  userAgent?: string,
): Promise<TokenPair> {
  let version = user.token_version;
  if (version === undefined) {
    const row = await one<{ token_version: number }>(
      `select coalesce(token_version, 0) as token_version from wasalni.users where id = $1`,
      [user.id],
    );
    version = Number(row?.token_version ?? 0);
  }
  const refresh = randomToken(32);
  const expires = addDays(env.refreshTokenTtlDays);
  const inserted = await q<{ id: string }>(
    `insert into wasalni.refresh_tokens (user_id, token_hash, expires_at, user_agent) values ($1,$2,$3,$4) returning id`,
    [user.id, sha256(refresh), expires.toISOString(), userAgent?.slice(0, 300) ?? null],
  );
  const access = signAccessToken({ ...user, token_version: version }, inserted[0]?.id);
  return {
    access_token: access,
    refresh_token: refresh,
    token_type: 'Bearer',
    expires_in: env.accessTokenTtl,
    refresh_expires_in: Math.floor((expires.getTime() - Date.now()) / 1000),
  };
}

export async function rotateRefreshToken(rawToken: string, userAgent?: string): Promise<{ tokens: TokenPair; user: AuthUser }> {
  const row = await one<{ id: string; user_id: string; expires_at: string; revoked_at: string | null }>(
    `select id, user_id, expires_at, revoked_at from wasalni.refresh_tokens where token_hash = $1`,
    [sha256(rawToken)],
  );
  if (!row) throw new ApiError(401, 'invalid_refresh_token', 'Refresh token is invalid, revoked or expired');
  if (row.revoked_at) {
    // A rotated token coming back means the copy is being replayed; end the family.
    await revokeAllForUser(row.user_id);
    throw new ApiError(401, 'refresh_token_reused', 'That refresh token was already used. Sign in again.');
  }
  if (new Date(row.expires_at).getTime() < Date.now()) {
    throw new ApiError(401, 'invalid_refresh_token', 'Refresh token is invalid, revoked or expired');
  }
  await q(`update wasalni.refresh_tokens set revoked_at = now() where id = $1`, [row.id]);
  const user = await getUserById(row.user_id);
  if (!user) throw unauthorized('Account no longer exists');
  const tokens = await issueTokens(user, userAgent);
  return { tokens, user };
}

export async function revokeRefreshToken(rawToken: string): Promise<void> {
  await q(`update wasalni.refresh_tokens set revoked_at = now() where token_hash = $1 and revoked_at is null`, [sha256(rawToken)]);
}

export async function revokeAllForUser(userId: string): Promise<void> {
  await q(`update wasalni.refresh_tokens set revoked_at = now() where user_id = $1 and revoked_at is null`, [userId]);
  await q(`update wasalni.users set token_version = token_version + 1 where id = $1`, [userId]);
}

export async function getUserById(id: string): Promise<AuthUser | null> {
  const row = await one<any>(
    `select u.id, u.email, u.role, u.status, u.full_name, u.phone, u.avatar_url,
            coalesce(u.token_version, 0) as token_version, a.status as driver_status
       from wasalni.users u
       left join wasalni.driver_applications a on a.driver_id = u.id
      where u.id = $1`,
    [id],
  );
  if (!row) return null;
  return {
    id: row.id,
    email: row.email,
    role: row.role as Role,
    status: row.status,
    full_name: row.full_name ?? null,
    phone: row.phone ?? null,
    avatar_url: row.avatar_url ?? null,
    driver_status: row.role === 'driver' ? row.driver_status ?? 'none' : null,
    token_version: Number(row.token_version ?? 0),
  };
}

export async function userFromRequest(req: { headers: Record<string, any> }): Promise<AuthUser | null> {
  const header = String(req.headers['authorization'] || '');
  const match = /^Bearer\s+(.+)$/i.exec(header.trim());
  if (!match) return null;
  let payload: any;
  try {
    payload = jwt.verify(match[1], env.jwtSecret);
  } catch {
    throw unauthorized('Access token is invalid or expired');
  }
  if (!payload || payload.typ !== 'access' || !payload.sub) throw unauthorized('Access token is invalid');
  if (payload.iss && payload.iss !== 'wasalni-api') throw unauthorized('Access token is invalid');
  const user = await getUserById(String(payload.sub));
  if (!user) throw unauthorized('Account no longer exists');
  if (Number(payload.tv ?? 0) !== user.token_version) throw unauthorized('That session was ended. Sign in again.');
  // Signing out revokes the session row; a token from that session is refused
  // here even though it has not reached its own expiry yet.
  if (typeof payload.sid === 'string' && !(await sessionIsOpen(payload.sid, user.id))) {
    throw unauthorized('That session was ended. Sign in again.');
  }
  if (user.status === 'suspended') {
    throw new ApiError(403, 'account_suspended', 'This account is suspended. Contact the fleet operator.');
  }
  return user;
}

export function publicUser(u: AuthUser) {
  return {
    id: u.id,
    full_name: u.full_name,
    email: u.email,
    phone: u.phone,
    role: u.role,
    status: u.status,
    avatar_url: u.avatar_url,
    driver_status: u.driver_status,
  };
}
