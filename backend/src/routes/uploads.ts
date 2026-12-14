import { z } from 'zod';
import fs from 'fs';
import path from 'path';
import crypto from 'crypto';
import multer from 'multer';
import { route } from '../http';
import { env } from '../env';
import { q } from '../db';
import { ApiError } from '../util';

const ALLOWED = new Set(['image/jpeg', 'image/png', 'image/webp', 'application/pdf']);

const storage = multer.diskStorage({
  destination: (_req, _file, cb) => {
    const dir = path.resolve(process.cwd(), env.uploadsDir);
    fs.mkdirSync(dir, { recursive: true });
    cb(null, dir);
  },
  filename: (_req, file, cb) => {
    const ext = path.extname(file.originalname || '').toLowerCase().slice(0, 8) || '.bin';
    cb(null, `${Date.now()}-${crypto.randomBytes(6).toString('hex')}${ext}`);
  },
});

const upload = multer({
  storage,
  limits: { fileSize: env.maxUploadMb * 1024 * 1024, files: 1 },
  fileFilter: (_req, file, cb) => {
    if (!ALLOWED.has(file.mimetype)) {
      cb(new ApiError(400, 'unsupported_file_type', 'المسموح: صور JPG/PNG/WebP أو PDF فقط'));
      return;
    }
    cb(null, true);
  },
});

route({
  method: 'post',
  path: '/api/uploads',
  tag: 'Uploads',
  summary: 'Upload one file (ID, licence, photo, chat attachment)',
  description: 'Multipart form-data with a single `file` field. Returns the public URL to send back as `national_id_front_url`, `photo_url`, `avatar_url` and so on. Images and PDF only, size limited by MAX_UPLOAD_MB.',
  auth: 'any',
  handler: async ({ req, user }) => {
    const middleware = upload.single('file');
    await new Promise<void>((resolve, reject) => {
      middleware(req as any, req.res as any, (err: any) => (err ? reject(err) : resolve()));
    });
    const file = (req as any).file;
    if (!file) throw new ApiError(400, 'file_required', 'ارفع ملف واحد في الحقل file');
    const url = `${env.publicBaseUrl}/uploads/${file.filename}`;
    const row = await q<any>(
      `insert into wasalni.uploads (owner_id, filename, stored_name, mime_type, byte_size, url)
       values ($1,$2,$3,$4,$5,$6) returning id, url, byte_size, mime_type`,
      [user!.id, file.originalname ?? file.filename, file.filename, file.mimetype, file.size, url],
    );
    return { id: row[0].id, url: row[0].url, byte_size: Number(row[0].byte_size), mime_type: row[0].mime_type };
  },
});

route({
  method: 'post',
  path: '/api/uploads/base64',
  tag: 'Uploads',
  summary: 'Upload one file as base64 (for clients without multipart)',
  auth: 'any',
  body: z.object({
    filename: z.string().trim().min(1).max(200),
    mime_type: z.string().trim().min(3).max(100),
    data_base64: z.string().min(10),
  }),
  handler: async ({ body, user }) => {
    if (!ALLOWED.has(body.mime_type)) throw new ApiError(400, 'unsupported_file_type', 'المسموح: صور JPG/PNG/WebP أو PDF فقط');
    const buffer = Buffer.from(body.data_base64.replace(/^data:[^;]+;base64,/, ''), 'base64');
    if (!buffer.length) throw new ApiError(400, 'empty_file', 'الملف فاضي');
    if (buffer.length > env.maxUploadMb * 1024 * 1024) throw new ApiError(413, 'file_too_large', `الحد ${env.maxUploadMb} ميجا`);
    const dir = path.resolve(process.cwd(), env.uploadsDir);
    fs.mkdirSync(dir, { recursive: true });
    const ext = path.extname(body.filename).toLowerCase().slice(0, 8) || '.bin';
    const stored = `${Date.now()}-${crypto.randomBytes(6).toString('hex')}${ext}`;
    fs.writeFileSync(path.join(dir, stored), buffer);
    const url = `${env.publicBaseUrl}/uploads/${stored}`;
    const row = await q<any>(
      `insert into wasalni.uploads (owner_id, filename, stored_name, mime_type, byte_size, url)
       values ($1,$2,$3,$4,$5,$6) returning id, url, byte_size, mime_type`,
      [user!.id, body.filename, stored, body.mime_type, buffer.length, url],
    );
    return { id: row[0].id, url: row[0].url, byte_size: Number(row[0].byte_size), mime_type: row[0].mime_type };
  },
});
