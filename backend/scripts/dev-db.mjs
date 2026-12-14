// Local Postgres for development, no server install needed: PGlite speaks the
// real Postgres wire protocol on a TCP port, so `pg` and `psql` connect to it
// exactly as they would to a normal Postgres.
//
//   node scripts/dev-db.mjs          # listens on 127.0.0.1:5433
//   DATABASE_URL=postgresql://postgres@127.0.0.1:5433/postgres npm run migrate
import { PGlite } from '@electric-sql/pglite';
import { PGLiteSocketServer } from '@electric-sql/pglite-socket';

const port = Number(process.env.PGLITE_PORT || 5433);
const dataDir = process.env.PGLITE_DIR || '/tmp/pglite-data';

const db = await PGlite.create({ dataDir });
const server = new PGLiteSocketServer({ db, port, host: '127.0.0.1' });
await server.start();
console.log(`[dev-db] Postgres (PGlite) listening on 127.0.0.1:${port}, data in ${dataDir}`);
