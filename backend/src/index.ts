import { createApp } from './app';
import { env, assertProductionConfig } from './env';
import { runMigrations } from './migrate';

async function main() {
  assertProductionConfig();
  if (env.runMigrations) {
    const applied = await runMigrations();
    if (applied.length) console.log(`[migrate] applied ${applied.join(', ')}`);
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
