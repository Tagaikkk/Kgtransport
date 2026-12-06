import { auth, createTestApp, deviceInfo, login, randomPhone, TestContext } from './support/app';

const API = '/api/v1';

describe('Auth by phone (OTP)', () => {
  let ctx: TestContext;
  beforeAll(async () => (ctx = await createTestApp()));
  afterAll(() => ctx.close());

  it('accepts any KG phone format, creates user on first login, returns tokens + profile', async () => {
    const phone = randomPhone(); // +99670XXXXXXX
    const local = `0${phone.slice(4, 7)} ${phone.slice(7, 10)}-${phone.slice(10)}`;

    const req = await ctx.http().post(`${API}/auth/otp/request`).send({ phone: local }).expect(200);
    expect(req.body).toEqual({ phone, channel: 'whatsapp', code_length: 6, expires_in: 120, resend_after: 60 });

    const res = await ctx.http()
      .post(`${API}/auth/otp/verify`)
      .send({ phone: local, code: ctx.otp.lastCode(phone), device: deviceInfo() })
      .expect(200);
    expect(res.body).toMatchObject({ token_type: 'Bearer', expires_in: 900, is_new: true });
    expect(res.body.user).toMatchObject({ phone, active_role: 'client', locale: 'ru', driver: null, full_name: null });
    expect(res.body.refresh_token).toMatch(/^[0-9a-f-]{36}\.[A-Za-z0-9_-]{43}$/);

    await ctx.redis.del(`otp:cooldown:${phone}`); // повторный вход раньше 60 с упёрся бы в кулдаун
    const again = await login(ctx, phone);
    expect(again.userId).toBe(res.body.user.id);
  });

  it('localizes errors by Accept-Language (ru by default, ky on request)', async () => {
    const ru = await ctx.http().post(`${API}/auth/otp/request`).send({ phone: '+7 701 123 45 67' }).expect(400);
    expect(ru.body).toEqual({ code: 'INVALID_PHONE', message: 'Неверный номер. Формат: +996 XXX XXX XXX' });

    const ky = await ctx.http().post(`${API}/auth/otp/request`).set('Accept-Language', 'ky-KG').send({ phone: '12345' }).expect(400);
    expect(ky.body.message).toBe('Номер туура эмес. Формат: +996 XXX XXX XXX');
  });

  it('returns field-level validation details', async () => {
    const res = await ctx.http().post(`${API}/auth/otp/verify`).send({ phone: randomPhone(), code: '12ab', device: { platform: 'web' } }).expect(400);
    expect(res.body.code).toBe('VALIDATION_FAILED');
    expect(Object.keys(res.body.details.fields)).toEqual(expect.arrayContaining(['code', 'device.device_id', 'device.platform']));
  });

  it('enforces resend cooldown', async () => {
    const phone = randomPhone();
    await ctx.http().post(`${API}/auth/otp/request`).send({ phone }).expect(200);
    const res = await ctx.http().post(`${API}/auth/otp/request`).send({ phone }).expect(429);
    expect(res.body.code).toBe('OTP_RESEND_TOO_EARLY');
    expect(res.body.details.retry_after).toBeGreaterThan(55);
    expect(res.body.message).toMatch(/через \d+ сек/);
  });

  it('counts attempts and burns the code after 5 wrong tries', async () => {
    const phone = randomPhone();
    await ctx.http().post(`${API}/auth/otp/request`).send({ phone }).expect(200);
    const good = ctx.otp.lastCode(phone);
    const bad = good === '000000' ? '111111' : '000000';

    for (const left of [4, 3, 2, 1]) {
      const r = await ctx.http().post(`${API}/auth/otp/verify`).send({ phone, code: bad, device: deviceInfo() }).expect(400);
      expect(r.body).toMatchObject({ code: 'OTP_INVALID', details: { attempts_left: left } });
    }
    const fifth = await ctx.http().post(`${API}/auth/otp/verify`).send({ phone, code: bad, device: deviceInfo() }).expect(429);
    expect(fifth.body.code).toBe('OTP_TOO_MANY_ATTEMPTS');

    const late = await ctx.http().post(`${API}/auth/otp/verify`).send({ phone, code: good, device: deviceInfo() }).expect(400);
    expect(late.body.code).toBe('OTP_EXPIRED');
  });

  it('releases cooldown when delivery fails, so the user can retry at once', async () => {
    const phone = randomPhone();
    ctx.otp.failNext = true;
    const fail = await ctx.http().post(`${API}/auth/otp/request`).send({ phone, channel: 'sms' }).expect(503);
    expect(fail.body.code).toBe('OTP_DELIVERY_FAILED');
    const ok = await ctx.http().post(`${API}/auth/otp/request`).send({ phone, channel: 'sms' }).expect(200);
    expect(ok.body.channel).toBe('sms');
  });

  it('supports fixed test codes (store review accounts) without sending anything', async () => {
    const before = ctx.otp.sent.length;
    await ctx.http().post(`${API}/auth/otp/request`).send({ phone: '+996 700 000 001' }).expect(200);
    await ctx.http().post(`${API}/auth/otp/verify`).send({ phone: '+996700000001', code: '111111', device: deviceInfo() }).expect(200);
    expect(ctx.otp.sent.length).toBe(before);
  });

  it('rotates refresh tokens and revokes the session when an old token is replayed', async () => {
    const s = await login(ctx);
    const r1 = await ctx.http().post(`${API}/auth/refresh`).send({ refresh_token: s.refresh }).expect(200);
    expect(r1.body.refresh_token).not.toBe(s.refresh);
    await ctx.http().get(`${API}/me`).set(auth({ access: r1.body.access_token })).expect(200);

    // повтор старого токена = утечка → вся сессия отозвана
    const replay = await ctx.http().post(`${API}/auth/refresh`).send({ refresh_token: s.refresh }).expect(401);
    expect(replay.body.code).toBe('REFRESH_INVALID');
    await ctx.http().post(`${API}/auth/refresh`).send({ refresh_token: r1.body.refresh_token }).expect(401);
  });

  it('logout revokes refresh; garbage tokens are rejected', async () => {
    const s = await login(ctx);
    await ctx.http().post(`${API}/auth/logout`).set(auth(s)).expect(204);
    await ctx.http().post(`${API}/auth/refresh`).send({ refresh_token: s.refresh }).expect(401);
    await ctx.http().post(`${API}/auth/refresh`).send({ refresh_token: 'not-a-token' }).expect(401);

    const noAuth = await ctx.http().get(`${API}/me`).expect(401);
    expect(noAuth.body.code).toBe('UNAUTHORIZED');
    await ctx.http().get(`${API}/me`).set('Authorization', 'Bearer x.y.z').expect(401);
  });

  it('re-login on the same device replaces the previous session', async () => {
    const phone = randomPhone();
    const device = deviceInfo();
    await ctx.http().post(`${API}/auth/otp/request`).send({ phone }).expect(200);
    const first = await ctx.http().post(`${API}/auth/otp/verify`).send({ phone, code: ctx.otp.lastCode(phone), device }).expect(200);
    await ctx.redis.del(`otp:cooldown:${phone}`);
    await ctx.http().post(`${API}/auth/otp/request`).send({ phone }).expect(200);
    await ctx.http().post(`${API}/auth/otp/verify`).send({ phone, code: ctx.otp.lastCode(phone), device }).expect(200);

    await ctx.http().post(`${API}/auth/refresh`).send({ refresh_token: first.body.refresh_token }).expect(401);
    const { rows } = await ctx.pool.query('SELECT count(*)::int AS n FROM user_devices WHERE device_id = $1', [device.device_id]);
    expect(rows[0].n).toBe(1);
  });
});

describe('Profile & role switch', () => {
  let ctx: TestContext;
  beforeAll(async () => (ctx = await createTestApp()));
  afterAll(() => ctx.close());

  it('updates name/locale and switches role to driver (creates driver profile)', async () => {
    const s = await login(ctx);
    const upd = await ctx.http().patch(`${API}/me`).set(auth(s)).send({ full_name: '  Азамат   Токтогулов ', locale: 'ky' }).expect(200);
    expect(upd.body).toMatchObject({ full_name: 'Азамат Токтогулов', locale: 'ky' });

    const sw = await ctx.http().put(`${API}/me/role`).set(auth(s)).send({ active_role: 'driver' }).expect(200);
    expect(sw.body.active_role).toBe('driver');
    expect(sw.body.driver).toMatchObject({ verification_status: 'draft', active_vehicle: null, rating: null });

    const back = await ctx.http().put(`${API}/me/role`).set(auth(s)).send({ active_role: 'client' }).expect(200);
    expect(back.body.driver.verification_status).toBe('draft'); // профиль водителя сохраняется
  });

  it('accepts only own uploaded avatar', async () => {
    const s = await login(ctx);
    const other = await login(ctx);

    const presign = await ctx.http().post(`${API}/uploads/presign`).set(auth(s)).send({ purpose: 'avatar', content_type: 'image/jpeg' }).expect(201);
    expect(presign.body.file_key).toMatch(new RegExp(`^avatar/${s.userId}/[0-9a-f-]{36}\\.jpg$`));

    const notUploaded = await ctx.http().patch(`${API}/me`).set(auth(s)).send({ avatar_key: presign.body.file_key }).expect(422);
    expect(notUploaded.body.code).toBe('INVALID_FILE_KEY');

    ctx.storage.uploaded.add(presign.body.file_key);
    await ctx.http().patch(`${API}/me`).set(auth(other)).send({ avatar_key: presign.body.file_key }).expect(422);

    const ok = await ctx.http().patch(`${API}/me`).set(auth(s)).send({ avatar_key: presign.body.file_key }).expect(200);
    expect(ok.body.avatar_url).toBe(`https://cdn.test/kgt-public/${presign.body.file_key}`);

    const pdf = await ctx.http().post(`${API}/uploads/presign`).set(auth(s)).send({ purpose: 'avatar', content_type: 'application/pdf' }).expect(422);
    expect(pdf.body.code).toBe('UNSUPPORTED_FILE_TYPE');
  });

  it('stores FCM token for the current device', async () => {
    const s = await login(ctx);
    await ctx.http().put(`${API}/me/device`).set(auth(s)).send({ fcm_token: 'fcm-123', app_version: '0.2.0' }).expect(204);
    const { rows } = await ctx.pool.query('SELECT fcm_token, app_version FROM user_devices WHERE device_id = $1', [s.deviceId]);
    expect(rows[0]).toEqual({ fcm_token: 'fcm-123', app_version: '0.2.0' });
  });
});
