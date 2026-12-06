import { INestApplication } from '@nestjs/common';
import { Test } from '@nestjs/testing';
import { hash } from '@node-rs/argon2';
import Redis from 'ioredis';
import { randomInt, randomUUID } from 'node:crypto';
import { Pool } from 'pg';
import request from 'supertest';
import { AppModule } from '../../src/app.module';
import { configureApp } from '../../src/bootstrap';
import { OtpChannel, OtpGateway, OtpMessage } from '../../src/infrastructure/otp/otp-gateway';
import { REDIS } from '../../src/infrastructure/redis/redis.tokens';
import { buildFileKey, PresignedUpload, StorageService, UploadPurpose } from '../../src/infrastructure/storage/storage.service';
import { generateTotpSecret } from '../../src/shared/crypto/totp';
import { testEnv } from './env';

/** Перехватывает коды вместо WhatsApp/SMS. */
export class FakeOtpGateway extends OtpGateway {
  readonly sent: OtpMessage[] = [];
  failNext = false;

  async deliver(msg: OtpMessage, preferred: OtpChannel): Promise<OtpChannel> {
    if (this.failNext) {
      this.failNext = false;
      const { AppError } = await import('../../src/shared/errors/app-error');
      throw new AppError('OTP_DELIVERY_FAILED', 503);
    }
    this.sent.push(msg);
    return preferred;
  }

  lastCode(phone: string): string {
    const m = [...this.sent].reverse().find((x) => x.phone === phone);
    if (!m) throw new Error(`no OTP sent to ${phone}`);
    return m.code;
  }
}

/** S3 в памяти: «загруженным» считается файл, для которого выдали presign и вызвали upload(). */
export class FakeStorage extends StorageService {
  readonly uploaded = new Set<string>();

  async createUpload(p: { purpose: UploadPurpose; ownerId: string; contentType: string }): Promise<PresignedUpload> {
    const fileKey = buildFileKey(p.purpose, p.ownerId, randomUUID(), p.contentType);
    return { url: 'https://s3.test/bucket', fields: { key: fileKey }, fileKey, expiresIn: 600, maxBytes: 1 };
  }
  async exists(fileKey: string): Promise<boolean> {
    return this.uploaded.has(fileKey);
  }
  publicUrl(fileKey: string): string {
    return `https://cdn.test/kgt-public/${fileKey}`;
  }
  async signedUrl(fileKey: string): Promise<string> {
    return `https://s3.test/private/${fileKey}?sig=test`;
  }
}

export interface TestContext {
  app: INestApplication;
  http: () => ReturnType<typeof request>;
  otp: FakeOtpGateway;
  storage: FakeStorage;
  pool: Pool;
  redis: Redis;
  close: () => Promise<void>;
}

export async function createTestApp(): Promise<TestContext> {
  const env = testEnv();
  const otp = new FakeOtpGateway();
  const storage = new FakeStorage();
  const moduleRef = await Test.createTestingModule({ imports: [AppModule.forRoot(env)] })
    .overrideProvider(OtpGateway)
    .useValue(otp)
    .overrideProvider(StorageService)
    .useValue(storage)
    .compile();
  const app = moduleRef.createNestApplication({ logger: false });
  configureApp(app, env);
  await app.init();

  const redis = app.get<Redis>(REDIS);
  await redis.flushdb();
  const pool = new Pool({ connectionString: env.DATABASE_URL, max: 2 });

  return {
    app,
    http: () => request(app.getHttpServer()),
    otp,
    storage,
    pool,
    redis,
    close: async () => {
      await pool.end();
      await app.close();
    },
  };
}

export const randomPhone = () => `+99670${randomInt(1_000_000, 9_999_999)}`;
export const randomPlate = () => `0${randomInt(1, 9)} KG ${randomInt(100, 999)} ${['ABC', 'KGZ', 'BKT', 'OSH'][randomInt(0, 4)]}`;
export const deviceInfo = () => ({ device_id: `test-${randomUUID()}`, platform: 'android', app_version: '0.1.0' });

export interface Session { phone: string; userId: string; access: string; refresh: string; deviceId: string }

export async function login(ctx: TestContext, phone = randomPhone(), headers: Record<string, string> = {}): Promise<Session> {
  await ctx.http().post('/api/v1/auth/otp/request').set(headers).send({ phone }).expect(200);
  const device = deviceInfo();
  const res = await ctx.http()
    .post('/api/v1/auth/otp/verify')
    .send({ phone, code: ctx.otp.lastCode(phone), device })
    .expect(200);
  return { phone, userId: res.body.user.id, access: res.body.access_token, refresh: res.body.refresh_token, deviceId: device.device_id };
}

/** Пользователь в роли водителя. */
export async function loginDriver(ctx: TestContext): Promise<Session> {
  const s = await login(ctx);
  await ctx.http().put('/api/v1/me/role').set(auth(s)).send({ active_role: 'driver' }).expect(200);
  return s;
}

export const auth = (s: { access: string }) => ({ Authorization: `Bearer ${s.access}` });

/** presign + «загрузка» файла: возвращает file_key, готовый к привязке. */
export async function upload(ctx: TestContext, s: Session, purpose: UploadPurpose, contentType = 'image/jpeg'): Promise<string> {
  const res = await ctx.http().post('/api/v1/uploads/presign').set(auth(s)).send({ purpose, content_type: contentType }).expect(201);
  ctx.storage.uploaded.add(res.body.file_key);
  return res.body.file_key;
}

export async function createAdmin(ctx: TestContext, role = 'moderator'): Promise<{ email: string; password: string; totpSecret: string }> {
  const email = `${role}-${randomUUID().slice(0, 8)}@test.kg`;
  const password = 'correct-horse-battery';
  const totpSecret = generateTotpSecret();
  await ctx.pool.query('INSERT INTO admin_users (email, password_hash, totp_secret, role) VALUES ($1, $2, $3, $4)', [
    email, await hash(password), totpSecret, role,
  ]);
  return { email, password, totpSecret };
}
