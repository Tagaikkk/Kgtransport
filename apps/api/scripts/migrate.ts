import { join } from 'node:path';
import { runMigrations } from '../src/infrastructure/db/migrator';

const url = process.env.DATABASE_URL;
if (!url) throw new Error('DATABASE_URL is required');

runMigrations(url, join(__dirname, '..', 'db', 'migrations'))
  .then((applied) => console.log(applied.length ? `done: ${applied.length} migration(s)` : 'up to date'))
  .catch((e) => {
    console.error(e.message);
    process.exit(1);
  });
