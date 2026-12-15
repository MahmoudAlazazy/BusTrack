import { Express, NextFunction, Request, Response } from 'express';
import { z } from 'zod';
import { env } from './env';
import { ApiError, pagination } from './util';
import { AuthUser, Role, userFromRequest } from './auth';

export type Tag = 'Auth' | 'Reference' | 'Uploads' | 'Notifications' | 'Chat' | 'Support' | 'Passenger' | 'Driver' | 'Admin';
export const TAG_ORDER: Tag[] = ['Auth', 'Reference', 'Uploads', 'Notifications', 'Chat', 'Support', 'Passenger', 'Driver', 'Admin'];

export type AuthLevel = 'public' | 'any' | 'passenger' | 'driver' | 'driver-approved' | 'admin';

export interface Ctx {
  req: Request;
  res: Response;
  user: AuthUser | null;
  body: any;
  query: any;
  params: any;
}

export interface RouteSpec {
  method: 'get' | 'post' | 'patch' | 'put' | 'delete';
  path: string;
  tag: Tag;
  summary: string;
  description?: string;
  auth: AuthLevel;
  /** A public route that still works when the bearer token is expired or stale, such as sign-out. */
  allowStaleToken?: boolean;
  body?: z.ZodTypeAny;
  query?: z.ZodTypeAny;
  params?: z.ZodTypeAny;
  responses?: Record<string, string>;
  handler: (ctx: Ctx) => Promise<any>;
}

export const routes: RouteSpec[] = [];

/** Every route is versioned: /api/auth/login is served at /api/v1/auth/login. */
export const API_VERSION = 'v1';
export function versionedPath(path: string): string {
  return path.replace(/^\/api\//, `/api/${API_VERSION}/`);
}

export function requestId(req: any): string {
  return (req && req.requestId) || 'unknown';
}

export function envelope(result: any, req: any) {
  return { data: result, meta: { request_id: requestId(req), api_version: API_VERSION } };
}

/** Validate with unknown fields refused (no mass assignment). */
function parseStrict<T>(schema: z.ZodTypeAny, value: unknown): T {
  const strict = (schema as any).strict ? (schema as any).strict() : schema;
  return strict.parse(value ?? {}) as T;
}

export function route(spec: RouteSpec): void {
  routes.push(spec);
}

const AUTH_LABEL: Record<AuthLevel, string> = {
  public: 'No token needed',
  any: 'Any signed-in account',
  passenger: 'Passenger accounts only',
  driver: 'Driver accounts only (approval not required)',
  'driver-approved': 'Driver accounts only, and the driver must be approved by the fleet operator',
  admin: 'Fleet admin only',
};

function checkRole(user: AuthUser, auth: AuthLevel, path: string): void {
  if (auth === 'public' || auth === 'any') return;
  const needed: Role | null = auth === 'admin' ? 'admin' : auth === 'passenger' ? 'passenger' : 'driver';
  if (needed && user.role !== needed) {
    throw new ApiError(
      403,
      'role_forbidden',
      `This endpoint belongs to the ${needed} API. Your token has role "${user.role}", so ${path} is refused.`,
      { required_role: needed, your_role: user.role, surface: path.split('/')[2] ?? null },
    );
  }
  if (auth === 'driver-approved' && user.driver_status !== 'approved') {
    throw new ApiError(
      403,
      'driver_not_approved',
      'Your driver account is waiting for the fleet operator to approve your documents, so driving actions are blocked until then.',
      { driver_status: user.driver_status ?? 'pending' },
    );
  }
}

export function registerRoutes(app: Express): void {
  for (const spec of routes) {
    const handler = async (req: Request, res: Response, next: NextFunction) => {
      try {
        let user: AuthUser | null = null;
        if (spec.allowStaleToken) {
          // Sign-out has to work with a token that just expired; the handler
          // reads the session id out of it itself.
          try {
            user = await userFromRequest(req);
          } catch {
            user = null;
          }
        } else {
          user = await userFromRequest(req);
        }
        if (spec.auth !== 'public' && !user) {
          throw new ApiError(401, 'unauthorized', 'This endpoint needs a Bearer access token');
        }
        if (user) checkRole(user, spec.auth, spec.path);
        const body = spec.body ? parseStrict<any>(spec.body, req.body) : req.body;
        const query = spec.query ? parseStrict<any>(spec.query, req.query) : req.query;
        const params = spec.params ? parseStrict<any>(spec.params, req.params) : req.params;
        const result = await spec.handler({ req, res, user, body, query, params });
        if (res.headersSent) return;
        if (result && typeof result === 'object' && '__status' in result && '__body' in result) {
          res.status(Number((result as any).__status)).json((result as any).__body);
          return;
        }
        if (result === undefined || result === null) {
          res.status(204).end();
          return;
        }
        res.status(200).json(envelope(result, req));
      } catch (err) {
        next(err);
      }
    };
    (app as any)[spec.method](versionedPath(spec.path), handler);
  }
}

/* ---------- OpenAPI generation ---------- */

function zodToSchema(schema: z.ZodTypeAny | undefined): any {
  if (!schema) return undefined;
  const def: any = (schema as any)._def;
  const typeName: string = def?.typeName ?? '';
  switch (typeName) {
    case 'ZodString': {
      const out: any = { type: 'string' };
      for (const check of def.checks ?? []) {
        if (check.kind === 'min') out.minLength = check.value;
        if (check.kind === 'max') out.maxLength = check.value;
        if (check.kind === 'email') out.format = 'email';
        if (check.kind === 'url') out.format = 'uri';
        if (check.kind === 'regex') out.pattern = String(check.regex);
      }
      return out;
    }
    case 'ZodNumber': {
      const out: any = { type: def.checks?.some((c: any) => c.kind === 'int') ? 'integer' : 'number' };
      for (const check of def.checks ?? []) {
        if (check.kind === 'min') out.minimum = check.value;
        if (check.kind === 'max') out.maximum = check.value;
      }
      return out;
    }
    case 'ZodBoolean':
      return { type: 'boolean' };
    case 'ZodArray':
      return { type: 'array', items: zodToSchema(def.type) ?? {} };
    case 'ZodEnum':
      return { type: 'string', enum: def.values };
    case 'ZodLiteral':
      return { const: def.value };
    case 'ZodOptional':
    case 'ZodNullable':
    case 'ZodDefault':
    case 'ZodEffects':
      return zodToSchema(def.innerType ?? def.schema) ?? {};
    case 'ZodObject': {
      const shape = def.shape();
      const properties: Record<string, any> = {};
      const required: string[] = [];
      for (const key of Object.keys(shape)) {
        properties[key] = zodToSchema(shape[key]) ?? {};
        const t = (shape[key] as any)._def?.typeName;
        if (t !== 'ZodOptional' && t !== 'ZodDefault') required.push(key);
      }
      return { type: 'object', properties, ...(required.length ? { required } : {}) };
    }
    case 'ZodUnion':
      return { anyOf: (def.options as z.ZodTypeAny[]).map((o) => zodToSchema(o)) };
    case 'ZodRecord':
      return { type: 'object', additionalProperties: true };
    default:
      return {};
  }
}

function pathParams(path: string): string[] {
  return Array.from(path.matchAll(/\{([^}]+)\}/g)).map((m) => m[1]);
}

export function buildOpenApi(): any {
  const paths: Record<string, any> = {};
  for (const spec of routes) {
    const oaPath = versionedPath(spec.path).replace(/:([A-Za-z0-9_]+)/g, '{$1}');
    const item = (paths[oaPath] = paths[oaPath] ?? {});
    const params: any[] = pathParams(oaPath).map((name) => ({ name, in: 'path', required: true, schema: { type: 'string' } }));
    if (spec.query) {
      const qs = zodToSchema(spec.query);
      for (const [name, schema] of Object.entries((qs?.properties ?? {}) as Record<string, any>)) {
        params.push({ name, in: 'query', required: Array.isArray(qs?.required) && qs.required.includes(name), schema });
      }
    }
    const responses: Record<string, any> = { '200': { description: 'Success' } };
    for (const [code, description] of Object.entries(spec.responses ?? {})) responses[code] = { description };
    if (spec.auth !== 'public') {
      responses['401'] = { description: 'Missing, invalid or expired access token' };
      responses['403'] = { description: `Refused by the role guard (${AUTH_LABEL[spec.auth]})` };
    }
    item[spec.method] = {
      tags: [spec.tag],
      summary: spec.summary,
      description: [spec.description, `**Access:** ${AUTH_LABEL[spec.auth]}`].filter(Boolean).join('\n\n'),
      operationId: `${spec.method}_${oaPath.replace(/[^A-Za-z0-9]+/g, '_').replace(/^_|_$/g, '')}`,
      ...(params.length ? { parameters: params } : {}),
      ...(spec.body ? { requestBody: { required: true, content: { 'application/json': { schema: zodToSchema(spec.body) } } } } : {}),
      responses,
      ...(spec.auth !== 'public' ? { security: [{ bearerAuth: [] }] } : { security: [] }),
    };
  }

  return {
    openapi: '3.0.3',
    info: {
      title: `${env.appName} API`,
      version: '1.0.0',
      description: [
        `Backend for ${env.appName}: the passenger app, the driver app and the fleet dashboard.`,
        '',
        'One account table, three roles, three surfaces:',
        '',
        '* **Passenger** - `/api/passenger/*` for the rider app (role `passenger`): request a ride, follow the bus, chat, history.',
        '* **Driver** - `/api/driver/*` for the driver app (role `driver`, and the documents must be approved by the fleet operator).',
        '* **Admin** - `/api/admin/*` for the fleet dashboard (role `admin`): fleet, drivers, applications, passengers, trips, suspension.',
        '',
        'Shared pieces (accounts, tokens, routes and stations, uploads, notifications, chat) sit in the groups above the three surfaces.',
        'A token from one surface is refused on another: the guard answers `403 role_forbidden`.',
        '',
        'Sign in with `POST /api/v1/auth/login`, then press **Authorize** and paste the `access_token`.',
      ].join('\n'),
    },
    servers: [{ url: env.publicBaseUrl }],
    tags: TAG_ORDER.map((name) => ({
      name,
      description:
        name === 'Auth'
          ? 'Accounts for all three roles: register, confirm the email, log in, refresh, reset the password, my profile.'
          : name === 'Reference'
          ? 'Bus routes and their stations, read by every client.'
          : name === 'Uploads'
          ? 'File uploads (ID documents, licence, photo, chat attachments) stored by the API.'
          : name === 'Notifications'
          ? 'Notification feed shared by all three surfaces.'
          : name === 'Chat'
          ? 'Passenger and driver chat threads.'
          : name === 'Passenger'
          ? 'Passenger app surface: /api/passenger/* (role passenger).'
          : name === 'Driver'
          ? 'Driver app surface: /api/driver/* (role driver, documents approved).'
          : 'Fleet dashboard surface: /api/admin/* (role admin).',
    })),
    components: { securitySchemes: { bearerAuth: { type: 'http', scheme: 'bearer', bearerFormat: 'JWT' } } },
    paths,
  };
}

export function docsHtml(): string {
  return `<!doctype html>
<html lang="ar" dir="rtl">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>${env.appName} API - Swagger</title>
  <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/swagger-ui-dist@5.17.14/swagger-ui.css" />
  <style>
    body { margin: 0; background: #fafafa; }
    .topbar { display: none; }
    .wasalni-header { background: #12203a; color: #fff; padding: 14px 22px; font-family: -apple-system, Segoe UI, Roboto, sans-serif; direction: ltr; }
    .wasalni-header b { letter-spacing: .12em; font-size: 13px; }
    .wasalni-header span { color: #9fb0cc; font-size: 13px; margin-left: 10px; }
  </style>
</head>
<body>
  <div class="wasalni-header"><b>WASALNI API</b><span>passenger · driver · fleet dashboard</span></div>
  <div id="swagger-ui"></div>
  <script src="https://cdn.jsdelivr.net/npm/swagger-ui-dist@5.17.14/swagger-ui-bundle.js"></script>
  <script>
    window.ui = SwaggerUIBundle({
      url: '/openapi.json',
      dom_id: '#swagger-ui',
      docExpansion: 'none',
      defaultModelsExpandDepth: -1,
      displayRequestDuration: true,
      filter: true,
      persistAuthorization: true,
      tryItOutEnabled: true,
      tagsSorter: (a, b) => {
        const order = ${JSON.stringify(TAG_ORDER)};
        const ia = order.indexOf(a), ib = order.indexOf(b);
        return (ia < 0 ? 99 : ia) - (ib < 0 ? 99 : ib);
      },
      operationsSorter: 'method'
    });
  </script>
</body>
</html>`;
}

export function parsePagination(query: any) {
  return pagination(query ?? {});
}
