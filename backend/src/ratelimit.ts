import { ApiError } from './util';

/// A small in-memory failure counter for the endpoints that can be guessed at:
/// signing in, and the six-digit codes. One API instance serves the fleet, so a
/// map is enough; it resets with the process, which is the right trade for a
/// brute-force brake.
interface Bucket {
  count: number;
  first: number;
}

const buckets = new Map<string, Bucket>();

export interface LimitOptions {
  /** How many failures are allowed inside the window. */
  max: number;
  /** Window length in milliseconds. */
  windowMs: number;
  /** What the caller was doing, for the message. */
  label: string;
}

export const LOGIN_LIMIT: LimitOptions = { max: 10, windowMs: 15 * 60_000, label: 'تسجيل الدخول' };
export const CODE_LIMIT: LimitOptions = { max: 5, windowMs: 15 * 60_000, label: 'الكود' };

function key(scope: string, id: string): string {
  return `${scope}:${id.toLowerCase()}`;
}

/** Refuses before the attempt is made, once the window is full. */
export function checkLimit(scope: string, id: string, options: LimitOptions): void {
  const bucket = buckets.get(key(scope, id));
  if (!bucket) return;
  if (Date.now() - bucket.first > options.windowMs) {
    buckets.delete(key(scope, id));
    return;
  }
  if (bucket.count >= options.max) {
    throw new ApiError(
      429,
      'too_many_attempts',
      `محاولات كتير على ${options.label}. استنى ربع ساعة وحاول تاني.`,
      { retry_after_seconds: Math.ceil((options.windowMs - (Date.now() - bucket.first)) / 1000) },
    );
  }
}

/** Records one failed attempt. */
export function recordFailure(scope: string, id: string, options: LimitOptions): void {
  const k = key(scope, id);
  const bucket = buckets.get(k);
  if (!bucket || Date.now() - bucket.first > options.windowMs) {
    buckets.set(k, { count: 1, first: Date.now() });
    return;
  }
  bucket.count += 1;
}

/** Clears the counter after a success, so a good sign-in is not punished. */
export function clearLimit(scope: string, id: string): void {
  buckets.delete(key(scope, id));
}

/** Housekeeping: drop windows that have expired, so the map cannot grow forever. */
export function sweepLimits(): void {
  const now = Date.now();
  for (const [k, bucket] of buckets) {
    if (now - bucket.first > 60 * 60_000) buckets.delete(k);
  }
}

setInterval(sweepLimits, 10 * 60_000).unref?.();
