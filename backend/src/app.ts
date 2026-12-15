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

  const origins = env.corsOrigins.split(',').map((v) => v.trim()).filter(Boolean);
  app.use(cors({ origin: origins.length ? origins : true, credentials: false, exposedHeaders: ['X-Request-Id'] }));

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
