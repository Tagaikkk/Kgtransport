import { Env, loadEnv } from '../../src/config/env';

export const TEST_DB = process.env.TEST_DATABASE_NAME ?? 'kgt_test';
export const PG_ADMIN_URL = process.env.TEST_PG_ADMIN_URL ?? 'postgres://kgt:kgt@127.0.0.1:5432/postgres';
export const TEST_DATABASE_URL = PG_ADMIN_URL.replace(/\/[^/]*$/, `/${TEST_DB}`);

/** Своя БД Redis на каждый воркер jest: набор сьютов одного воркера идёт последовательно, и flushdb
 * в начале сьюта не стирает коды OTP у соседей, которые работают параллельно. */
const workerRedisDb = 1 + ((Number(process.env.JEST_WORKER_ID ?? '1') - 1) % 15);

export function testEnv(overrides: Record<string, string> = {}): Env {
  return loadEnv({
    NODE_ENV: 'test',
    DATABASE_URL: TEST_DATABASE_URL,
    REDIS_URL: process.env.TEST_REDIS_URL ?? `redis://127.0.0.1:6379/${workerRedisDb}`,
    JWT_ACCESS_SECRET: 'test-access-secret-0123456789abcdef0123',
    ADMIN_JWT_SECRET: 'test-admin-secret-0123456789abcdef01234',
    OTP_HMAC_SECRET: 'test-otp-hmac-secret-0123456789abcdef012',
    OTP_TEST_CODES: '+996700000001:111111',
    S3_ACCESS_KEY: 'test',
    S3_SECRET_KEY: 'test',
    S3_PUBLIC_BASE_URL: 'https://cdn.test/kgt-public',
    PUBLIC_API_URL: 'https://api.test',
    PAYMENTS_TEST_PROVIDER: 'true',
    FREEDOMPAY_MERCHANT_ID: '555001',
    FREEDOMPAY_SECRET_KEY: 'test-freedompay-secret',
    ...overrides,
  });
}
