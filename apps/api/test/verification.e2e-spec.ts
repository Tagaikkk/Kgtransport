import { base32Decode, totpAt } from '../src/shared/crypto/totp';
import { auth, createAdmin, createTestApp, login, loginDriver, randomPlate, Session, TestContext, upload } from './support/app';

const API = '/api/v1';
const nextYear = `${new Date().getFullYear() + 3}-06-30`;
const totp = (secret: string) => totpAt(base32Decode(secret), Date.now() / 1000);

async function adminToken(ctx: TestContext, role = 'moderator'): Promise<string> {
  const a = await createAdmin(ctx, role);
  const res = await ctx.http().post(`${API}/admin/auth/login`).send({ email: a.email, password: a.password, totp_code: totp(a.totpSecret) }).expect(200);
  return res.body.access_token;
}

async function addDoc(ctx: TestContext, s: Session, type: string, vehicleId?: string) {
  const key = await upload(ctx, s, 'document', 'application/pdf');
  const res = await ctx.http().post(`${API}/me/documents`).set(auth(s)).send({ type, file_key: key, vehicle_id: vehicleId }).expect(201);
  return res.body;
}

/** Водитель + машина, всё загружено и отправлено на проверку. */
async function submittedDriver(ctx: TestContext) {
  const d = await loginDriver(ctx);
  const car = await ctx.http().post(`${API}/me/vehicles`).set(auth(d))
    .send({ category_code: 'sedan', make: 'Honda', model: 'Fit', plate_number: randomPlate(), specs: { seats: 4 } }).expect(201);
  const docs = {
    front: await addDoc(ctx, d, 'driver_license_front'),
    back: await addDoc(ctx, d, 'driver_license_back'),
    selfie: await addDoc(ctx, d, 'selfie_with_license'),
    regFront: await addDoc(ctx, d, 'vehicle_reg_front', car.body.id),
    regBack: await addDoc(ctx, d, 'vehicle_reg_back', car.body.id),
  };
  const photo = await upload(ctx, d, 'vehicle_photo');
  await ctx.http().post(`${API}/me/vehicles/${car.body.id}/photos`).set(auth(d)).send({ file_key: photo, kind: 'front' }).expect(201);
  await ctx.http().post(`${API}/me/verification/submit`).set(auth(d))
    .send({ license_number: 'ab 1234567', license_categories: 'b,c', license_expires_at: nextYear }).expect(200);
  return { d, vehicleId: car.body.id as string, docs };
}

describe('Driver verification', () => {
  let ctx: TestContext;
  beforeAll(async () => (ctx = await createTestApp()));
  afterAll(() => ctx.close());

  it('shows what is missing and refuses incomplete submission', async () => {
    const d = await loginDriver(ctx);
    const car = await ctx.http().post(`${API}/me/vehicles`).set(auth(d))
      .send({ category_code: 'porter', make: 'Hyundai', model: 'Porter II', plate_number: randomPlate(), specs: { payload_kg: 1500 } }).expect(201);

    const st = await ctx.http().get(`${API}/me/verification`).set(auth(d)).expect(200);
    expect(st.body.driver).toMatchObject({ status: 'draft', missing: ['driver_license_front', 'driver_license_back', 'selfie_with_license'] });
    expect(st.body.vehicles[0]).toMatchObject({ id: car.body.id, status: 'draft', missing: ['vehicle_reg_front', 'vehicle_reg_back', 'photos'] });

    const mismatch = await ctx.http().post(`${API}/me/documents`).set(auth(d))
      .send({ type: 'vehicle_reg_front', file_key: await upload(ctx, d, 'document') }).expect(422);
    expect(mismatch.body.code).toBe('DOCUMENT_TARGET_MISMATCH');

    await addDoc(ctx, d, 'driver_license_front');
    const res = await ctx.http().post(`${API}/me/verification/submit`).set(auth(d)).send({}).expect(422);
    expect(res.body.code).toBe('VERIFICATION_INCOMPLETE');
    expect(res.body.details.missing.driver).toEqual(['driver_license_back', 'selfie_with_license', 'license_number', 'license_expires_at']);
    expect(res.body.details.missing.vehicles[car.body.id]).toEqual(['vehicle_reg_front', 'vehicle_reg_back', 'photos']);

    const expired = await ctx.http().post(`${API}/me/verification/submit`).set(auth(d))
      .send({ license_number: 'AB1234567', license_expires_at: '2020-01-01' }).expect(422);
    expect(expired.body.code).toBe('LICENSE_EXPIRED');
  });

  it('full cycle: submit → moderator rejects one document → re-upload → approve', async () => {
    const { d, vehicleId, docs } = await submittedDriver(ctx);
    const st = await ctx.http().get(`${API}/me/verification`).set(auth(d)).expect(200);
    expect(st.body.driver).toMatchObject({ status: 'pending', license: { number: 'AB 1234567', categories: 'B,C', expires_at: nextYear } });
    expect(st.body.vehicles[0].status).toBe('pending');

    // на проверке менять нельзя
    const locked = await ctx.http().post(`${API}/me/documents`).set(auth(d))
      .send({ type: 'selfie_with_license', file_key: await upload(ctx, d, 'document') }).expect(409);
    expect(locked.body.code).toBe('VERIFICATION_LOCKED');
    await ctx.http().patch(`${API}/me/vehicles/${vehicleId}`).set(auth(d)).send({ plate_number: randomPlate() }).expect(409);

    const admin = await adminToken(ctx);
    const queue = await ctx.http().get(`${API}/admin/verification/queue`).set(auth({ access: admin })).expect(200);
    expect(queue.body).toEqual(expect.arrayContaining([
      expect.objectContaining({ kind: 'driver', id: d.userId, user: expect.objectContaining({ phone: d.phone }) }),
      expect.objectContaining({ kind: 'vehicle', id: vehicleId }),
    ]));

    const card = await ctx.http().get(`${API}/admin/verification/drivers/${d.userId}`).set(auth({ access: admin })).expect(200);
    expect(card.body.documents).toHaveLength(3);
    expect(card.body.documents[0].url).toMatch(/^https:\/\/s3\.test\/private\/document\//);

    await ctx.http().post(`${API}/admin/verification/drivers/${d.userId}/reject`).set(auth({ access: admin }))
      .send({ reason: 'Фото оборота ВУ размыто', document_ids: [docs.back.id] }).expect(204);

    const afterReject = await ctx.http().get(`${API}/me/verification`).set(auth(d)).expect(200);
    expect(afterReject.body.driver).toMatchObject({ status: 'rejected', rejection_reason: 'Фото оборота ВУ размыто', missing: ['driver_license_back'] });
    const statuses = Object.fromEntries(afterReject.body.driver.documents.map((x: { type: string; status: string }) => [x.type, x.status]));
    expect(statuses).toEqual({ driver_license_front: 'approved', driver_license_back: 'rejected', selfie_with_license: 'approved' });

    await addDoc(ctx, d, 'driver_license_back');
    await ctx.http().post(`${API}/me/verification/submit`).set(auth(d)).send({ vehicle_ids: [] }).expect(200);
    await ctx.http().post(`${API}/admin/verification/drivers/${d.userId}/approve`).set(auth({ access: admin })).expect(204);
    await ctx.http().post(`${API}/admin/verification/vehicles/${vehicleId}/approve`).set(auth({ access: admin })).expect(204);

    const twice = await ctx.http().post(`${API}/admin/verification/vehicles/${vehicleId}/approve`).set(auth({ access: admin })).expect(409);
    expect(twice.body.code).toBe('INVALID_STATE');

    const me = await ctx.http().get(`${API}/me`).set(auth(d)).expect(200);
    expect(me.body.driver).toMatchObject({ verification_status: 'approved', active_vehicle: { id: vehicleId, verification_status: 'approved' } });

    const { rows } = await ctx.pool.query('SELECT action FROM admin_audit_log WHERE entity_id IN ($1, $2) ORDER BY id', [d.userId, vehicleId]);
    expect(rows.map((r) => r.action)).toEqual(['driver.reject', 'driver.approve', 'vehicle.approve']);
  });

  it('approved vehicle goes back to moderation only when verified data changes', async () => {
    const { d, vehicleId } = await submittedDriver(ctx);
    const admin = await adminToken(ctx);
    await ctx.http().post(`${API}/admin/verification/vehicles/${vehicleId}/approve`).set(auth({ access: admin })).expect(204);

    const color = await ctx.http().patch(`${API}/me/vehicles/${vehicleId}`).set(auth(d)).send({ color: 'белый' }).expect(200);
    expect(color.body.verification_status).toBe('approved');

    const seats = await ctx.http().patch(`${API}/me/vehicles/${vehicleId}`).set(auth(d)).send({ specs: { seats: 7 } }).expect(200);
    expect(seats.body).toMatchObject({ verification_status: 'draft', specs: { seats: 7 } });
  });

  it('moderator cannot reject documents of another object', async () => {
    const a = await submittedDriver(ctx);
    const b = await submittedDriver(ctx);
    const admin = await adminToken(ctx);
    const res = await ctx.http().post(`${API}/admin/verification/drivers/${a.d.userId}/reject`).set(auth({ access: admin }))
      .send({ reason: 'чужой документ', document_ids: [b.docs.front.id] }).expect(422);
    expect(res.body.code).toBe('DOCUMENT_TARGET_MISMATCH');
  });
});

describe('Admin access', () => {
  let ctx: TestContext;
  beforeAll(async () => (ctx = await createTestApp()));
  afterAll(() => ctx.close());

  it('requires password + TOTP', async () => {
    const a = await createAdmin(ctx);
    const noTotp = await ctx.http().post(`${API}/admin/auth/login`).send({ email: a.email, password: a.password }).expect(401);
    expect(noTotp.body.code).toBe('ADMIN_INVALID_CREDENTIALS');
    await ctx.http().post(`${API}/admin/auth/login`).send({ email: a.email, password: 'wrong-password', totp_code: totp(a.totpSecret) }).expect(401);
    await ctx.http().post(`${API}/admin/auth/login`).send({ email: 'nobody@test.kg', password: a.password, totp_code: '123456' }).expect(401);
    const ok = await ctx.http().post(`${API}/admin/auth/login`).send({ email: a.email.toUpperCase(), password: a.password, totp_code: totp(a.totpSecret) }).expect(200);
    expect(ok.body.admin).toMatchObject({ email: a.email, role: 'moderator' });
  });

  it('separates user and admin tokens and enforces roles', async () => {
    const user = await login(ctx);
    await ctx.http().get(`${API}/admin/verification/queue`).set(auth(user)).expect(401);

    const support = await adminToken(ctx, 'support');
    const res = await ctx.http().get(`${API}/admin/verification/queue`).set(auth({ access: support })).expect(403);
    expect(res.body.code).toBe('FORBIDDEN');
    await ctx.http().get(`${API}/me`).set(auth({ access: support })).expect(401);

    const superadmin = await adminToken(ctx, 'superadmin');
    await ctx.http().get(`${API}/admin/verification/queue`).set(auth({ access: superadmin })).expect(200);
  });

  it('blocking a user kills sessions and login; unblocking restores', async () => {
    const user = await login(ctx);
    const support = await adminToken(ctx, 'support');
    await ctx.http().post(`${API}/admin/users/${user.userId}/block`).set(auth({ access: support })).send({ reason: 'мошенничество' }).expect(204);

    await ctx.http().post(`${API}/auth/refresh`).send({ refresh_token: user.refresh }).expect(401);
    await ctx.redis.del(`otp:cooldown:${user.phone}`);
    await ctx.http().post(`${API}/auth/otp/request`).send({ phone: user.phone }).expect(200);
    const blocked = await ctx.http().post(`${API}/auth/otp/verify`)
      .send({ phone: user.phone, code: ctx.otp.lastCode(user.phone), device: { device_id: 'blocked-device-1', platform: 'android' } }).expect(403);
    expect(blocked.body.code).toBe('USER_BLOCKED');

    await ctx.http().post(`${API}/admin/users/${user.userId}/unblock`).set(auth({ access: support })).send({}).expect(204);
    await ctx.redis.del(`otp:cooldown:${user.phone}`);
    await login(ctx, user.phone);
  });
});
