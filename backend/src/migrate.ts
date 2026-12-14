import fs from 'fs';
import path from 'path';
import { pool } from './db';

const MIGRATIONS_DIR = path.resolve(__dirname, '..', 'migrations');

/** Applies every migrations/*.sql file once, in filename order, inside a transaction. */
export async function runMigrations(): Promise<string[]> {
  await pool.query('create schema if not exists wasalni');
  await pool.query(`create table if not exists wasalni.schema_migrations (
    name text primary key, applied_at timestamptz not null default now()
  )`);

  const files = fs.readdirSync(MIGRATIONS_DIR).filter((f) => f.endsWith('.sql')).sort();
  const applied: string[] = [];
  for (const file of files) {
    const done = await pool.query('select 1 from wasalni.schema_migrations where name = $1', [file]);
    if (done.rowCount) continue;
    const sql = fs.readFileSync(path.join(MIGRATIONS_DIR, file), 'utf8');
    const client = await pool.connect();
    try {
      await client.query('begin');
      await client.query(sql);
      await client.query('insert into wasalni.schema_migrations (name) values ($1)', [file]);
      await client.query('commit');
      applied.push(file);
    } catch (err) {
      await client.query('rollback');
      throw new Error(`Migration ${file} failed: ${(err as Error).message}`);
    } finally {
      client.release();
    }
  }
  return applied;
}

if (require.main === module) {
  runMigrations()
    .then((applied) => {
      console.log(applied.length ? `applied: ${applied.join(', ')}` : 'nothing to apply');
      return pool.end();
    })
    .then(() => process.exit(0))
    .catch((err) => {
      console.error(err.message);
      process.exit(1);
    });
}
