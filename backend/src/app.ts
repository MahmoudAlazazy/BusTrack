import express, { NextFunction, Request, Response } from 'express';
import cors from 'cors';
import path from 'path';
import crypto from 'crypto';
import { ZodError } from 'zod';
import { env } from './env';
import { ApiError } from './util';
import { buildOpenApi, docsHtml, registerRoutes } from './http';
import './routes/auth';
import './routes/reference';
import './routes/uploads';
import './routes/notifications';
import './routes/chat';
import './routes/support';
import './routes/passenger';
import './routes/driver';
import './routes/admin';

export function createApp() {
  const app = express();
  app.set('trust proxy', 1);

  app.use((req: Request, _res: Response, next: NextFunction) => {
    (req as any).requestId = String(req.headers['x-request-id'] || crypto.randomUUID());
    next();
  });

  // Only the fleet console and local development may call this API from a
  // browser. Reflecting whatever origin asked (the old behaviour) let any page
  // read the API with a signed-in user's token, so an unlisted origin is
  // refused here instead. Phone apps send no Origin header and are unaffected.
  const configured = env.corsOrigins.split(',').map((v) => v.trim()).filter(Boolean);
  const origins = configured.length
    ? configured
    : ['https://wasalni-fleet-console.onrender.com', 'http://localhost:3000', 'http://localhost:5173'];
  app.use(
    cors({
      origin: (origin, callback) => {
        if (!origin) return callback(null, true);
        if (origins.includes(origin)) return callback(null, true);
        return callback(null, false);
      },
      credentials: false,
      exposedHeaders: ['X-Request-Id'],
    }),
  );

  // The headers a browser needs to treat this API as JSON only: no framing, no
  // MIME sniffing, no referrer leakage, and HTTPS enforced where it is served
  // over TLS.
  app.use((req: Request, res: Response, next: NextFunction) => {
    res.setHeader('X-Content-Type-Options', 'nosniff');
    res.setHeader('X-Frame-Options', 'DENY');
    res.setHeader('Referrer-Policy', 'no-referrer');
    res.setHeader('Cross-Origin-Resource-Policy', 'same-site');
    if (req.secure || req.headers['x-forwarded-proto'] === 'https') {
      res.setHeader('Strict-Transport-Security', 'max-age=31536000; includeSubDomains');
    }
    if (req.path === '/docs' || req.path.startsWith('/docs')) {
      // The API reference is a page with its own inline script and styles.
      res.setHeader('Content-Security-Policy', "default-src 'self'; style-src 'self' 'unsafe-inline'; script-src 'self' 'unsafe-inline'; img-src 'self' data:; frame-ancestors 'none'");
    } else {
      res.setHeader('Content-Security-Policy', "default-src 'none'; frame-ancestors 'none'");
    }
    next();
  });

  app.use(express.json({ limit: `${env.maxUploadMb}mb` }));
  app.use(express.urlencoded({ extended: true }));
  app.use('/uploads', express.static(path.resolve(process.cwd(), env.uploadsDir), { fallthrough: true, maxAge: '1h' }));

  app.get('/healthz', async (_req, res) => {
    const { ping } = await import('./db');
    const db = await ping();
    res.status(db ? 200 : 503).json({ status: db ? 'ok' : 'degraded', db, app: env.appName, uptime_s: Math.round(process.uptime()) });
  });

  app.get('/openapi.json', (_req, res) => res.json(buildOpenApi()));
  app.get('/docs', (_req, res) => res.type('html').send(docsHtml()));
  app.get('/', (_req, res) => res.redirect('/docs'));

  registerRoutes(app);

  app.use((req: Request, res: Response) => {
    res.status(404).json({ error: { code: 'not_found', message: `No route for ${req.method} ${req.path}` }, meta: { request_id: (req as any).requestId, api_version: 'v1' } });
  });

  app.use((err: any, req: Request, res: Response, _next: NextFunction) => {
    const meta = { request_id: (req as any).requestId, api_version: 'v1' };
    if (err instanceof ZodError) {
      res.status(400).json({ error: { code: 'validation_error', message: 'The request body or query is not valid.', details: err.issues.map((i) => ({ path: i.path.join('.'), message: i.message, code: i.code })) }, meta });
      return;
    }
    if (err instanceof ApiError) {
      res.status(err.status).json({ error: { code: err.code, message: err.message, details: err.details }, meta });
      return;
    }
    if (err && typeof err.status === 'number' && err.status >= 400 && err.status < 500) {
      res.status(err.status).json({ error: { code: err.code || 'bad_request', message: err.message }, meta });
      return;
    }
    console.error('[error]', err);
    res.status(500).json({ error: { code: 'internal_error', message: 'Something went wrong on the server.' }, meta });
  });

  return app;
}
