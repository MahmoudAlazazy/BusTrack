import { createApp } from './app';
import { env, assertProductionConfig } from './env';
import { runMigrations } from './migrate';
import { seedDatabase } from './seed';

async function main() {
  assertProductionConfig();
  if (env.runMigrations) {
    const applied = await runMigrations();
    if (applied.length) console.log(`[migrate] applied ${applied.join(', ')}`);
  }
  // A fresh deploy has no data. SEED_DEMO=true fills the routes, the demo
  // accounts and a couple of live requests once, at boot.
  if (process.env.SEED_DEMO === 'true') {
    const { one } = await import('./db');
    const existing = await one(`select count(*)::int as count from wasalni.users`);
    if (!existing || Number(existing.count) === 0) {
      await seedDatabase();
      console.log('[seed] demo data created at boot');
    }
  }
  const app = createApp();
  app.listen(env.port, () => {
    console.log(`[boot] ${env.appName} API listening on ${env.port} (${env.publicBaseUrl})`);
    console.log(`[boot] docs at ${env.publicBaseUrl}/docs`);
  });
}

main().catch((err) => {
  console.error('[boot] failed:', err);
  process.exit(1);
});
