import { z } from 'zod';

const bool = z.enum(['true', 'false']).transform((v) => v === 'true');

export const envSchema = z
  .object({
    NODE_ENV: z.enum(['development', 'test', 'production']).default('development'),
    PORT: z.coerce.number().int().positive().default(3000),
    TRUST_PROXY: bool.default(false),

    DATABASE_URL: z.string().min(1),
    DATABASE_POOL_MAX: z.coerce.number().int().positive().default(10),
    REDIS_URL: z.string().min(1).default('redis://localhost:6379'),

    JWT_ACCESS_SECRET: z.string().min(32),
    JWT_ACCESS_TTL_SEC: z.coerce.number().int().positive().default(900),
    REFRESH_TTL_DAYS: z.coerce.number().int().positive().default(60),
    ADMIN_JWT_SECRET: z.string().min(32),
    ADMIN_JWT_TTL_SEC: z.coerce.number().int().positive().default(8 * 3600),

    OTP_HMAC_SECRET: z.string().min(32),
    /** console — код в лог (dev); live — реальные каналы (WhatsApp → SMS) */
    OTP_PROVIDER: z.enum(['console', 'live']).default('console'),
    /** "+996700000000:111111,+996..." — фиксированные коды для ревью Google Play / QA, без отправки */
    OTP_TEST_CODES: z.string().default(''),
    WHATSAPP_API_URL: z.string().default('https://graph.facebook.com/v23.0'),
    WHATSAPP_TOKEN: z.string().optional(),
    WHATSAPP_PHONE_NUMBER_ID: z.string().optional(),
    WHATSAPP_OTP_TEMPLATE: z.string().default('login_code'),
    /** Языки шаблона authentication в WhatsApp; кыргызский может отсутствовать — по умолчанию ru */
    WHATSAPP_OTP_LANG_RU: z.string().default('ru'),
    WHATSAPP_OTP_LANG_KY: z.string().default('ru'),

    S3_ENDPOINT: z.string().optional(),
    S3_REGION: z.string().default('us-east-1'),
    S3_ACCESS_KEY: z.string().min(1),
    S3_SECRET_KEY: z.string().min(1),
    S3_FORCE_PATH_STYLE: bool.default(true),
    S3_BUCKET_PUBLIC: z.string().default('kgt-public'),
    S3_BUCKET_PRIVATE: z.string().default('kgt-private'),
    /** Базовый URL публичного бакета/CDN: <base>/<file_key> */
    S3_PUBLIC_BASE_URL: z.string().min(1),

    /** Внешний URL API — из него строятся адреса колбэков платёжных агрегаторов */
    PUBLIC_API_URL: z.string().url().default('http://localhost:3000'),
    /** Origins админ-панели через запятую */
    CORS_ORIGINS: z.string().default(''),

    /** Тестовый провайдер: пополнение проходит сразу, без денег. Только dev/staging. */
    PAYMENTS_TEST_PROVIDER: bool.default(false),
    FREEDOMPAY_API_URL: z.string().url().default('https://api.freedompay.kg'),
    FREEDOMPAY_MERCHANT_ID: z.string().optional(),
    FREEDOMPAY_SECRET_KEY: z.string().optional(),
    FREEDOMPAY_TESTING_MODE: bool.default(true),
  })
  .superRefine((env, ctx) => {
    if (env.NODE_ENV === 'production' && env.OTP_PROVIDER === 'console') {
      ctx.addIssue({ code: 'custom', path: ['OTP_PROVIDER'], message: 'console OTP is forbidden in production' });
    }
    if (env.NODE_ENV === 'production' && env.PAYMENTS_TEST_PROVIDER) {
      ctx.addIssue({ code: 'custom', path: ['PAYMENTS_TEST_PROVIDER'], message: 'test payment provider is forbidden in production' });
    }
    if (env.OTP_PROVIDER === 'live' && (!env.WHATSAPP_TOKEN || !env.WHATSAPP_PHONE_NUMBER_ID)) {
      ctx.addIssue({ code: 'custom', path: ['WHATSAPP_TOKEN'], message: 'WHATSAPP_TOKEN and WHATSAPP_PHONE_NUMBER_ID are required for OTP_PROVIDER=live' });
    }
  });

export type Env = z.infer<typeof envSchema>;

export function loadEnv(source: Record<string, string | undefined> = process.env): Env {
  const parsed = envSchema.safeParse(source);
  if (!parsed.success) {
    const issues = parsed.error.issues.map((i) => `  ${i.path.join('.')}: ${i.message}`).join('\n');
    throw new Error(`Invalid environment configuration:\n${issues}`);
  }
  return parsed.data;
}
