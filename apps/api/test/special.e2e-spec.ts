import { auth, createTestApp, login, TestContext } from './support/app';
import { API, approvedDriver, assertLedgerConsistent, balance, som, topUp } from './support/market';

const BISHKEK = { lat: 42.8700, lng: 74.5900 };
const CRANE_BASE = { lat: 42.8500, lng: 74.6000, address: 'ул. Ахунбаева 1' };
const TOKMOK = { lat: 42.8421, lng: 75.3015, address: 'Токмок, промзона' };
const inTwoDays = new Date(Date.now() + 2 * 86400_000).toISOString();

describe('Special equipment map', () => {
  let ctx: TestContext;
  beforeAll(async () => (ctx = await createTestApp()));
  afterAll(async () => {
    await assertLedgerConsistent(ctx);
    await ctx.close();
  });

  const listingBody = (base = CRANE_BASE, extra: Record<string, unknown> = {}) => ({
    base, service_radius_km: 30, price_per_hour: som(2500), min_hours: 2, with_operator: true, description: 'Автокран Ивановец', is_published: true, ...extra,
  });

  async function publishedOwner(category: string, base = CRANE_BASE, extra: Record<string, unknown> = {}) {
    const o = await approvedDriver(ctx, category);
    await topUp(ctx, o, som(500));
    await ctx.http().put(`${API}/me/special/listings/${o.vehicleId}`).set(auth(o)).send(listingBody(base, extra)).expect(200);
    return o;
  }

  it('listing needs a verified special vehicle, a price and work access', async () => {
    const o = await approvedDriver(ctx, 'crane');
    const broke = await ctx.http().put(`${API}/me/special/listings/${o.vehicleId}`).set(auth(o)).send(listingBody()).expect(402);
    expect(broke.body.code).toBe('BALANCE_TOO_LOW');
    // черновик без публикации можно сохранить без баланса
    const draft = await ctx.http().put(`${API}/me/special/listings/${o.vehicleId}`).set(auth(o)).send(listingBody(CRANE_BASE, { is_published: false })).expect(200);
    expect(draft.body).toMatchObject({ is_published: false, status: 'free', specs: { lift_capacity_t: 25, boom_reach_m: 31 }, owner: { phone: o.phone } });
    const noPrice = await ctx.http().put(`${API}/me/special/listings/${o.vehicleId}`).set(auth(o))
      .send(listingBody(CRANE_BASE, { price_per_hour: undefined, is_published: false })).expect(400);
    expect(noPrice.body.code).toBe('VALIDATION_FAILED');

    const sedan = await approvedDriver(ctx, 'sedan');
    const wrong = await ctx.http().put(`${API}/me/special/listings/${sedan.vehicleId}`).set(auth(sedan)).send(listingBody()).expect(422);
    expect(wrong.body.code).toBe('VEHICLE_NOT_SUITABLE');
  });

  it('map search filters by specs, status and service radius', async () => {
    const crane = await publishedOwner('crane');
    const exc = await publishedOwner('excavator', TOKMOK, { service_radius_km: 10, price_per_hour: undefined, price_per_shift: som(12000) });
    const ids = (body: { vehicle_id: string }[]) => body.map((l) => l.vehicle_id).filter((id) => [crane.vehicleId, exc.vehicleId].includes(id));
    const search = async (q: Record<string, unknown>) => (await ctx.http().get(`${API}/special/listings`).query({ ...BISHKEK, ...q }).expect(200)).body;

    const all = await search({ radius_km: 100 });
    expect(ids(all).sort()).toEqual([crane.vehicleId, exc.vehicleId].sort());
    const craneCard = all.find((l: { vehicle_id: string }) => l.vehicle_id === crane.vehicleId);
    expect(craneCard).toMatchObject({ serves_point: true, owner: { phone: null }, vehicle: { plate_number: null, category_code: 'crane' } });
    expect(all.find((l: { vehicle_id: string }) => l.vehicle_id === exc.vehicleId)).toMatchObject({ serves_point: false, specs: { bucket_volume_m3: 1.2 } });

    expect(ids(await search({ radius_km: 100, min_lift_t: 20, min_boom_m: 30 }))).toEqual([crane.vehicleId]);
    expect(ids(await search({ radius_km: 100, min_lift_t: 30 }))).toEqual([]);
    expect(ids(await search({ radius_km: 100, min_bucket_m3: 1 }))).toEqual([exc.vehicleId]);
    expect(ids(await search({ radius_km: 100, category: 'excavator' }))).toEqual([exc.vehicleId]);
    expect(ids(await search({ radius_km: 100, serves: true }))).toEqual([crane.vehicleId]);
    expect(ids(await search({ radius_km: 20 }))).toEqual([crane.vehicleId]);

    await ctx.http().put(`${API}/me/special/listings/${crane.vehicleId}/status`).set(auth(crane)).send({ status: 'busy' }).expect(200);
    expect(ids(await search({ radius_km: 20, only_free: true }))).toEqual([]);
    expect((await search({ radius_km: 20 })).find((l: { vehicle_id: string }) => l.vehicle_id === crane.vehicleId).status).toBe('busy');
    await ctx.http().put(`${API}/me/special/listings/${crane.vehicleId}/status`).set(auth(crane)).send({ status: 'offline' }).expect(200);
    expect(ids(await search({ radius_km: 20 }))).toEqual([]);

    const stranger = await login(ctx);
    await ctx.http().put(`${API}/me/special/listings/${exc.vehicleId}/status`).set(auth(stranger)).send({ status: 'busy' }).expect(404);
  });

  it('request → accept (fixed commission) → start/complete; cancel after accept refunds', async () => {
    const owner = await publishedOwner('crane');
    const c = await login(ctx);
    const work = { ...BISHKEK, address: 'ЖК Ала-Арча, блок 3' };

    const tooShort = await ctx.http().post(`${API}/special/listings/${owner.vehicleId}/requests`).set(auth(c)).send({ work, start_at: inTwoDays, hours: 1 }).expect(400);
    expect(tooShort.body.details.min_hours).toBe(2);
    const own = await ctx.http().post(`${API}/special/listings/${owner.vehicleId}/requests`).set(auth(owner)).send({ work, start_at: inTwoDays, hours: 3 }).expect(422);
    expect(own.body.code).toBe('CANNOT_DEAL_WITH_SELF');
    const far = await ctx.http().post(`${API}/special/listings/${owner.vehicleId}/requests`).set(auth(c))
      .send({ work: { ...TOKMOK }, start_at: inTwoDays, hours: 3 }).expect(422);
    expect(far.body).toMatchObject({ code: 'OUT_OF_SERVICE_AREA', message: 'Место работ за пределами радиуса подачи техники (30 км)' });

    const r = await ctx.http().post(`${API}/special/listings/${owner.vehicleId}/requests`).set(auth(c))
      .send({ work, start_at: inTwoDays, hours: 3, comment: 'Поднять плиты на 4 этаж' }).expect(201);
    expect(r.body).toMatchObject({ status: 'pending', estimated_price: som(7500) });
    const dup = await ctx.http().post(`${API}/special/listings/${owner.vehicleId}/requests`).set(auth(c)).send({ work, start_at: inTwoDays, hours: 4 }).expect(409);
    expect(dup.body.code).toBe('REQUEST_ALREADY_EXISTS');

    const incoming = await ctx.http().get(`${API}/me/special/requests`).set(auth(owner)).expect(200);
    expect(incoming.body[0]).toMatchObject({ id: r.body.id, customer: { id: c.userId, phone: null } });
    await ctx.http().post(`${API}/special/requests/${r.body.id}/start`).set(auth(owner)).expect(409);
    await ctx.http().post(`${API}/special/requests/${r.body.id}/accept`).set(auth(c)).expect(404);

    await ctx.http().post(`${API}/special/requests/${r.body.id}/accept`).set(auth(owner)).expect(201);
    expect(await balance(ctx, owner)).toBe(som(300)); // фиксированная комиссия 200 сом
    const sent = await ctx.http().get(`${API}/me/special/requests/sent`).set(auth(c)).expect(200);
    expect(sent.body[0]).toMatchObject({ status: 'accepted', listing: { owner: { phone: owner.phone } } });
    expect((await ctx.http().get(`${API}/me/special/requests`).set(auth(owner)).expect(200)).body[0].customer.phone).toBe(c.phone);

    await ctx.http().post(`${API}/special/requests/${r.body.id}/start`).set(auth(owner)).expect(201);
    expect((await ctx.http().get(`${API}/special/listings/${owner.vehicleId}`).expect(200)).body.status).toBe('busy');
    await ctx.http().post(`${API}/special/requests/${r.body.id}/complete`).set(auth(owner)).expect(201);
    const card = (await ctx.http().get(`${API}/special/listings/${owner.vehicleId}`).expect(200)).body;
    expect(card).toMatchObject({ status: 'free', owner: { completed_count: 1 }, photos: [] });
    await ctx.http().post(`${API}/reviews`).set(auth(c)).send({ module: 'special', entity_id: r.body.id, rating: 4, comment: 'Вовремя' }).expect(201);

    const r2 = await ctx.http().post(`${API}/special/listings/${owner.vehicleId}/requests`).set(auth(c)).send({ work, start_at: inTwoDays, hours: 2 }).expect(201);
    await ctx.http().post(`${API}/special/requests/${r2.body.id}/accept`).set(auth(owner)).expect(201);
    expect(await balance(ctx, owner)).toBe(som(100));
    await ctx.http().post(`${API}/special/requests/${r2.body.id}/cancel`).set(auth(c)).expect(204);
    expect(await balance(ctx, owner)).toBe(som(300));
    const n = await ctx.http().get(`${API}/me/notifications`).set(auth(owner)).expect(200);
    expect(n.body.items[0].type).toBe('special.request_cancelled');
  });
});
