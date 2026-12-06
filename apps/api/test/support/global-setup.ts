import { join } from 'node:path';
import { Client } from 'pg';
import { runMigrations } from '../../src/infrastructure/db/migrator';
import { PG_ADMIN_URL, TEST_DATABASE_URL, TEST_DB } from './env';

/** Чистая БД на каждый прогон: пересоздаём и накатываем те же миграции, что и в проде. */
export default async function globalSetup(): Promise<void> {
  const admin = new Client({ connectionString: PG_ADMIN_URL });
  await admin.connect();
  await admin.query(`DROP DATABASE IF EXISTS ${TEST_DB} WITH (FORCE)`);
  await admin.query(`CREATE DATABASE ${TEST_DB}`);
  await admin.end();
  await runMigrations(TEST_DATABASE_URL, join(__dirname, '..', '..', 'db', 'migrations'), () => undefined);
}
