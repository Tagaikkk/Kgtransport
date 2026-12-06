import { auth, createTestApp, login, Session, TestContext } from './support/app';
import { API, approvedDriver, assertLedgerConsistent, balance, som, topUp } from './support/market';

const ALA_TOO = { lat: 42.8765, lng: 74.6037, address: 'пл. Ала-Тоо' };
const OSH_BAZAAR = { lat: 42.8747, lng: 74.5711, address: 'Ошский рынок' };
const NEAR = { lat: 42.8800, lng: 74.6100 };
const OSH_CITY = { lat: 40.5283, lng: 72.7985 };

describe('Cargo auction', () => {
  let ctx: TestContext;
  beforeAll(async () => (ctx = await createTestApp()));
  afterAll(async () => {
    await assertLedgerConsistent(ctx);
    await ctx.close();
  });

  const order = async (customer: Session, extra: Record<string, unknown> = {}) =>
    (await ctx.http().post(`${API}/cargo/orders`).set(auth(customer)).send({
      category_code: 'porter', pickup: ALA_TOO, dropoff: OSH_BAZAAR, cargo_type: 'furniture',
      description: 'Диван и 2 кресла', weight_kg: 120, loaders_needed: 1, offered_price: som(1500), ...extra,
    }).expect(201)).body;

  async function onlineDriver(category = 'porter', money = som(500), at = NEAR) {
    const d = await approvedDriver(ctx, category);
    if (money) await topUp(ctx, d, money);
    await ctx.http().put(`${API}/me/presence`).set(auth(d)).send({ vehicle_id: d.vehicleId, status: 'free', ...at }).expect(200);
    return d;
  }

  it('drivers nearby see the order; far or unsuitable ones do not', async () => {
    const c = await login(ctx);
    const o = await order(c);
    expect(o).toMatchObject({ status: 'searching', offered_price: som(1500), offers_count: 0, customer: { phone: null } });
    expect(o.distance_m).toBeGreaterThan(2500);
    expect(o.distance_m).toBeLessThan(3000);

    const near = await onlineDriver();
    const list = await ctx.http().get(`${API}/cargo/orders/nearby`).query(NEAR).set(auth(near)).expect(200);
    const seen = list.body.find((x: { id: string }) => x.id === o.id);
    expect(seen).toMatchObject({ my_offer: null, customer: { phone: null } });
    expect(seen.distance_to_pickup_m).toBeGreaterThan(500);
    expect(seen.distance_to_pickup_m).toBeLessThan(1000);

    const far = await onlineDriver('porter', som(500), OSH_CITY);
    const farList = await ctx.http().get(`${API}/cargo/orders/nearby`).query(OSH_CITY).set(auth(far)).expect(200);
    expect(farList.body.find((x: { id: string }) => x.id === o.id)).toBeUndefined();

    // спринтер видит только заказы без категории или под спринтер
    const sprinter = await onlineDriver('sprinter');
    const sList = await ctx.http().get(`${API}/cargo/orders/nearby`).query(NEAR).set(auth(sprinter)).expect(200);
    expect(sList.body.find((x: { id: string }) => x.id === o.id)).toBeUndefined();
    const wrong = await ctx.http().post(`${API}/cargo/orders/${o.id}/offers`).set(auth(sprinter)).send({ vehicle_id: sprinter.vehicleId }).expect(422);
    expect(wrong.body.code).toBe('VEHICLE_NOT_SUITABLE');

    const sedan = await approvedDriver(ctx, 'sedan');
    const noCargo = await ctx.http().put(`${API}/me/presence`).set(auth(sedan)).send({ vehicle_id: sedan.vehicleId, status: 'free', ...NEAR }).expect(422);
    expect(noCargo.body.code).toBe('VEHICLE_NOT_SUITABLE');
  });

  it('offers → customer accepts one: commission charged, others declined, contacts opened, step-by-step progress', async () => {
    const c = await login(ctx);
    const o = await order(c);
    const a = await onlineDriver();
    const b = await onlineDriver();

    const fa = await ctx.http().post(`${API}/cargo/orders/${o.id}/offers`).set(auth(a)).send({ vehicle_id: a.vehicleId }).expect(201);
    expect(fa.body).toMatchObject({ price: som(1500), status: 'active', driver: { phone: null }, vehicle: { plate_number: null } });
    const dup = await ctx.http().post(`${API}/cargo/orders/${o.id}/offers`).set(auth(a)).send({ vehicle_id: a.vehicleId, price: som(1400) }).expect(409);
    expect(dup.body.code).toBe('OFFER_ALREADY_SENT');
    const fb = await ctx.http().post(`${API}/cargo/orders/${o.id}/offers`).set(auth(b)).send({ vehicle_id: b.vehicleId, price: som(1800), eta_minutes: 15 }).expect(201);

    const view = await ctx.http().get(`${API}/cargo/orders/${o.id}`).set(auth(c)).expect(200);
    expect(view.body).toMatchObject({ viewer_role: 'customer', offers_count: 2 });
    expect(view.body.offers.map((f: { price: number }) => f.price)).toEqual([som(1500), som(1800)]);
    const n = await ctx.http().get(`${API}/me/notifications`).set(auth(c)).expect(200);
    expect(n.body.items.map((x: { type: string }) => x.type)).toEqual(['cargo.offer_received', 'cargo.offer_received']);

    const assigned = await ctx.http().post(`${API}/cargo/orders/${o.id}/offers/${fb.body.id}/accept`).set(auth(c)).expect(201);
    expect(assigned.body).toMatchObject({ status: 'assigned', final_price: som(1800) });
    expect(await balance(ctx, b)).toBe(som(500) - som(180)); // 10%
    expect(await balance(ctx, a)).toBe(som(500));
    await ctx.http().post(`${API}/cargo/orders/${o.id}/offers/${fa.body.id}/accept`).set(auth(c)).expect(409);

    const customerView = await ctx.http().get(`${API}/cargo/orders/${o.id}`).set(auth(c)).expect(200);
    expect(customerView.body.offers).toEqual([expect.objectContaining({ id: fb.body.id, status: 'accepted', driver: expect.objectContaining({ phone: b.phone }) })]);
    const driverView = await ctx.http().get(`${API}/cargo/orders/${o.id}`).set(auth(b)).expect(200);
    expect(driverView.body).toMatchObject({ viewer_role: 'driver', customer: { phone: c.phone } });
    await ctx.http().get(`${API}/cargo/orders/${o.id}`).set(auth(a)).expect(404);

    // занятый водитель не берёт второй заказ
    const other = await order(await login(ctx));
    const busy = await ctx.http().post(`${API}/cargo/orders/${other.id}/offers`).set(auth(b)).send({ vehicle_id: b.vehicleId }).expect(409);
    expect(busy.body.code).toBe('DRIVER_HAS_ACTIVE_ORDER');
    const presence = await ctx.http().put(`${API}/me/presence`).set(auth(b)).send({ vehicle_id: b.vehicleId, status: 'free', ...NEAR }).expect(200);
    expect(presence.body.status).toBe('busy');

    await ctx.http().post(`${API}/cargo/orders/${o.id}/status`).set(auth(b)).send({ status: 'loading' }).expect(409);
    for (const status of ['arrived', 'loading', 'in_transit', 'completed']) {
      await ctx.http().post(`${API}/cargo/orders/${o.id}/status`).set(auth(b)).send({ status }).expect(201);
    }
    const jobs = await ctx.http().get(`${API}/me/cargo/jobs`).set(auth(b)).expect(200);
    expect(jobs.body[0]).toMatchObject({ id: o.id, status: 'completed', customer: { phone: null } });
    await ctx.http().post(`${API}/reviews`).set(auth(c)).send({ module: 'cargo', entity_id: o.id, rating: 5 }).expect(201);
    const after = await ctx.http().put(`${API}/me/presence`).set(auth(b)).send({ vehicle_id: b.vehicleId, status: 'free', ...NEAR }).expect(200);
    expect(after.body.status).toBe('free');
  });

  it('raise price, customer cancel refunds commission, driver release reopens the order', async () => {
    const c = await login(ctx);
    const o = await order(c, { category_code: undefined });
    const low = await ctx.http().post(`${API}/cargo/orders/${o.id}/raise`).set(auth(c)).send({ price: som(1500) }).expect(422);
    expect(low.body.code).toBe('PRICE_MUST_INCREASE');
    const raised = await ctx.http().post(`${API}/cargo/orders/${o.id}/raise`).set(auth(c)).send({ price: som(2000) }).expect(201);
    expect(raised.body.offered_price).toBe(som(2000));

    const d = await onlineDriver('sprinter');
    const f = await ctx.http().post(`${API}/cargo/orders/${o.id}/offers`).set(auth(d)).send({ vehicle_id: d.vehicleId }).expect(201);
    await ctx.http().post(`${API}/cargo/orders/${o.id}/offers/${f.body.id}/accept`).set(auth(c)).expect(201);
    expect(await balance(ctx, d)).toBe(som(300));

    await ctx.http().post(`${API}/cargo/orders/${o.id}/release`).set(auth(d)).send({ reason: 'Сломался' }).expect(204);
    const reopened = await ctx.http().get(`${API}/cargo/orders/${o.id}`).set(auth(c)).expect(200);
    expect(reopened.body).toMatchObject({ status: 'searching', final_price: null, offers: [] });
    expect(await balance(ctx, d)).toBe(som(300)); // отказ водителя — комиссия не возвращается

    const d2 = await onlineDriver('porter');
    const f2 = await ctx.http().post(`${API}/cargo/orders/${o.id}/offers`).set(auth(d2)).send({ vehicle_id: d2.vehicleId }).expect(201);
    await ctx.http().post(`${API}/cargo/orders/${o.id}/offers/${f2.body.id}/accept`).set(auth(c)).expect(201);
    expect(await balance(ctx, d2)).toBe(som(300));
    await ctx.http().post(`${API}/cargo/orders/${o.id}/cancel`).set(auth(c)).send({ reason: 'Передумал' }).expect(204);
    expect(await balance(ctx, d2)).toBe(som(500));
    const n = await ctx.http().get(`${API}/me/notifications`).set(auth(d2)).expect(200);
    expect(n.body.items[0]).toMatchObject({ type: 'cargo.order_cancelled', payload: { order_id: o.id } });
  });

  it('offer needs enough balance for the commission; expired orders take no offers', async () => {
    const c = await login(ctx);
    const pricey = await order(c, { offered_price: som(5000) });
    const d = await onlineDriver('porter', som(200));
    const poor = await ctx.http().post(`${API}/cargo/orders/${pricey.id}/offers`).set(auth(d)).send({ vehicle_id: d.vehicleId }).expect(402);
    expect(poor.body).toMatchObject({ code: 'INSUFFICIENT_BALANCE', message: 'Недостаточно средств: нужно 500 сом, на балансе 200 сом' });

    const stale = await order(c);
    await ctx.pool.query(`UPDATE cargo_orders SET expires_at = now() - interval '1 minute' WHERE id = $1`, [stale.id]);
    const late = await ctx.http().post(`${API}/cargo/orders/${stale.id}/offers`).set(auth(d)).send({ vehicle_id: d.vehicleId }).expect(409);
    expect(late.body.code).toBe('ORDER_NOT_AVAILABLE');
    expect((await ctx.http().get(`${API}/cargo/orders/${stale.id}`).set(auth(c)).expect(200)).body.status).toBe('expired');

    const unverified = await login(ctx);
    await ctx.http().get(`${API}/cargo/orders/nearby`).query({ lat: 55, lng: 37 }).set(auth(unverified)).expect(400);
  });
});
