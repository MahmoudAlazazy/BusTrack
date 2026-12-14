import 'dotenv/config';

function str(name: string, fallback = ''): string {
  const v = process.env[name];
  return v === undefined || v === '' ? fallback : v;
}
function num(name: string, fallback: number): number {
  const v = process.env[name];
  const n = v ? Number(v) : NaN;
  return Number.isFinite(n) ? n : fallback;
}
function bool(name: string, fallback: boolean): boolean {
  const v = process.env[name];
  if (v === undefined || v === '') return fallback;
  return ['1', 'true', 'yes', 'on'].includes(v.toLowerCase());
}

/** The placeholder from .env.example. Refused in production, tolerated locally. */
export const DEV_JWT_SECRET = 'dev-only-secret-change-me';

export const env = {
  port: num('PORT', 8080),
  // Render injects RENDER_EXTERNAL_URL; it is the truth for the public host.
  publicBaseUrl: (str('RENDER_EXTERNAL_URL') || str('PUBLIC_BASE_URL') || `http://localhost:${num('PORT', 8080)}`).replace(/\/+$/, ''),
  appName: str('APP_NAME', 'وصلني'),
  corsOrigins: str('CORS_ORIGINS', ''),

  databaseUrl: str('DATABASE_URL'),
  databaseSsl: bool('DATABASE_SSL', false),
  runMigrations: bool('RUN_MIGRATIONS', true),

  jwtSecret: str('JWT_SECRET', DEV_JWT_SECRET),
  accessTokenTtl: num('ACCESS_TOKEN_TTL', 900),
  refreshTokenTtlDays: num('REFRESH_TOKEN_TTL_DAYS', 30),
  verificationCodeTtlMinutes: num('VERIFICATION_CODE_TTL_MINUTES', 30),
  passwordResetTtlMinutes: num('PASSWORD_RESET_TTL_MINUTES', 60),

  // false = a new account can sign in at once, which is what a fresh build of
  // the app needs while no mail sender is connected yet.
  requireEmailVerification: bool('REQUIRE_EMAIL_VERIFICATION', false),

  // How long a passenger's ride request stays offerable to drivers before it
  // expires. The driver app draws a 45-second countdown on the request card.
  rideRequestTtlSeconds: num('RIDE_REQUEST_TTL_SECONDS', 45),

  uploadsDir: str('UPLOADS_DIR', 'uploads'),
  maxUploadMb: num('MAX_UPLOAD_MB', 8),
};

export const isProd = process.env.NODE_ENV === 'production';
const MIN_JWT_SECRET_LENGTH = 32;

/** Refuse to boot in production with a missing, short or placeholder signing key. */
export function assertProductionConfig(): void {
  if (!isProd) {
    if (env.jwtSecret === DEV_JWT_SECRET) {
      console.warn('[boot] JWT_SECRET is the development placeholder; fine locally, refused in production');
    }
    return;
  }
  if (!env.jwtSecret || env.jwtSecret === DEV_JWT_SECRET) {
    throw new Error('JWT_SECRET is not set (or is the development placeholder). Set a long random value before starting in production.');
  }
  if (env.jwtSecret.length < MIN_JWT_SECRET_LENGTH) {
    throw new Error(`JWT_SECRET is shorter than ${MIN_JWT_SECRET_LENGTH} characters. Use a long random value.`);
  }
  if (!env.databaseUrl) throw new Error('DATABASE_URL is not set.');
}
