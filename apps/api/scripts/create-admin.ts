/**
 * Создание администратора: npm run admin:create -- --email moderator@example.kg --role moderator
 * Печатает одноразовый пароль и otpauth-ссылку для Google Authenticator (покажите QR и удалите вывод).
 */
import { hash } from '@node-rs/argon2';
import { randomBytes } from 'node:crypto';
import { Client } from 'pg';
import { generateTotpSecret, totpUri } from '../src/shared/crypto/totp';

const ROLES = ['superadmin', 'moderator', 'support', 'finance'];

async function main() {
  const args = Object.fromEntries(
    process.argv.slice(2).reduce<string[][]>((acc, a, i, all) => (a.startsWith('--') ? [...acc, [a.slice(2), all[i + 1]]] : acc), []),
  );
  const email = String(args.email ?? '').toLowerCase();
  const role = String(args.role ?? 'moderator');
  if (!/^\S+@\S+\.\S+$/.test(email) || !ROLES.includes(role)) {
    throw new Error(`usage: --email <email> --role <${ROLES.join('|')}>`);
  }

  const password = randomBytes(12).toString('base64url');
  const totpSecret = generateTotpSecret();
  const client = new Client({ connectionString: process.env.DATABASE_URL });
  await client.connect();
  try {
    await client.query('INSERT INTO admin_users (email, password_hash, totp_secret, role) VALUES ($1, $2, $3, $4)', [
      email, await hash(password), totpSecret, role,
    ]);
  } finally {
    await client.end();
  }
  console.log(`admin created: ${email} (${role})\npassword: ${password}\n2FA: ${totpUri(totpSecret, email)}`);
}

main().catch((e) => {
  console.error(e.message);
  process.exit(1);
});
