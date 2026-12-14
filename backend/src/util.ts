import crypto from 'crypto';

export class ApiError extends Error {
  status: number;
  code: string;
  details?: unknown;
  constructor(status: number, code: string, message: string, details?: unknown) {
    super(message);
    this.status = status;
    this.code = code;
    this.details = details;
  }
}

export const badRequest = (message: string, details?: unknown) => new ApiError(400, 'bad_request', message, details);
export const unauthorized = (message = 'Missing or invalid access token') => new ApiError(401, 'unauthorized', message);
export const forbidden = (message: string, code = 'forbidden') => new ApiError(403, code, message);
export const notFound = (message = 'Not found') => new ApiError(404, 'not_found', message);
export const conflict = (message: string, code = 'conflict') => new ApiError(409, code, message);

export function sha256(value: string): string {
  return crypto.createHash('sha256').update(value).digest('hex');
}
export function randomCode(digits = 6): string {
  const max = 10 ** digits;
  return String(crypto.randomInt(0, max)).padStart(digits, '0');
}
export function randomToken(bytes = 32): string {
  return crypto.randomBytes(bytes).toString('hex');
}
export function addMinutes(minutes: number): Date {
  return new Date(Date.now() + minutes * 60_000);
}
export function addDays(days: number): Date {
  return new Date(Date.now() + days * 86_400_000);
}
export function addSeconds(seconds: number): Date {
  return new Date(Date.now() + seconds * 1000);
}

export function pagination(query: Record<string, unknown>): { page: number; limit: number; offset: number } {
  const page = Math.max(1, Number(query.page ?? 1) || 1);
  const limit = Math.min(100, Math.max(1, Number(query.limit ?? 20) || 20));
  return { page, limit, offset: (page - 1) * limit };
}

export function list<T>(items: T[], total: number, page: number, limit: number) {
  return { items, page, limit, total, has_more: page * limit < total };
}

export function maskEmail(email: string): string {
  const [name, domain] = email.split('@');
  if (!domain) return email;
  return `${name.slice(0, 2)}${'*'.repeat(Math.max(1, name.length - 2))}@${domain}`;
}

/** Minutes-ago helper used by the request cards ("منذ دقيقتين"). */
export function minutesAgo(iso: string | Date | null | undefined): number | null {
  if (!iso) return null;
  const then = new Date(iso).getTime();
  if (!Number.isFinite(then)) return null;
  return Math.max(0, Math.round((Date.now() - then) / 60_000));
}
