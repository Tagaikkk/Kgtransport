import { auth, createTestApp, login, TestContext } from './support/app';
import { adminToken, API, approvedDriver, som, topUp } from './support/market';

describe('Admin console', () => {
  let ctx: TestContext;
  beforeAll(async () => (ctx = await createTestApp()));
  afterAll(() => ctx.close());

  it('dashboard stats, user search and card, deal feeds', async () => {
    const support = await adminToken(ctx, 'support');
    const d = await approvedDriver(ctx, 'porter');
    await topUp(ctx, d, som(300));
    const c = await login(ctx);
    await ctx.http().post(`${API}/cargo/orders`).set(auth(c)).send({
      pickup: { lat: 42.87, lng: 74.6, address: 'Склад' }, dropoff: { lat: 42.85, lng: 74.58, address: 'Дом' }, cargo_type: 'other', offered_price: som(800),
    }).expect(201);

    const stats = await ctx.http().get(`${API}/admin/stats`).set(auth({ access: support })).expect(200);
    expect(stats.body).toMatchObject({ users: expect.any(Number), drivers_approved: expect.any(Number), cargo_searching: expect.any(Number) });
    expect(stats.body.cargo_searching).toBeGreaterThan(0);

    const found = await ctx.http().get(`${API}/admin/users`).query({ q: d.phone.slice(-7) }).set(auth({ access: support })).expect(200);
    expect(found.body).toEqual([expect.objectContaining({ id: d.userId, driver_status: 'approved', balance: som(300) })]);

    const card = await ctx.http().get(`${API}/admin/users/${d.userId}`).set(auth({ access: support })).expect(200);
    expect(card.body).toMatchObject({ phone: d.phone, balance: som(300), vehicles: [expect.objectContaining({ category_code: 'porter' })] });
    expect(card.body.ledger[0]).toMatchObject({ type: 'topup', amount: som(300) });

    const deals = await ctx.http().get(`${API}/admin/deals`).query({ module: 'cargo' }).set(auth({ access: support })).expect(200);
    expect(deals.body[0]).toMatchObject({ status: 'searching', title: 'Склад → Дом', customer_phone: c.phone, price: som(800) });
    for (const module of ['intercity', 'special']) await ctx.http().get(`${API}/admin/deals`).query({ module }).set(auth({ access: support })).expect(200);

    const moderator = await adminToken(ctx, 'moderator');
    await ctx.http().get(`${API}/admin/deals`).query({ module: 'cargo' }).set(auth({ access: moderator })).expect(403);
  });
});
