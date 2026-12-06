import { freedomPaySignature, parseFreedomPayXml, verifyFreedomPay } from '../src/modules/billing/domain/freedompay';
import { auth, createTestApp, login, TestContext } from './support/app';
import { adminToken, API, assertLedgerConsistent, balance, som, topUp } from './support/market';

const FP_SECRET = 'test-freedompay-secret';

describe('Localities', () => {
  let ctx: TestContext;
  beforeAll(async () => (ctx = await createTestApp()));
  afterAll(() => ctx.close());

  it('finds by ru, ky and latin spelling; empty query returns popular', async () => {
    const http = ctx.http();
    const byKy = await http.get(`${API}/localities`).query({ q: 'Өзгөн' }).expect(200);
    expect(byKy.body[0]).toMatchObject({ name_ru: 'Узген', name_ky: 'Өзгөн', region_id: 8 });
    const byLatin = await ctx.http().get(`${API}/localities`).query({ q: 'karakol' }).expect(200);
    expect(byLatin.body[0].name_ru).toBe('Каракол');
    const typo = await ctx.http().get(`${API}/localities`).query({ q: 'карабалта' }).expect(200);
    expect(typo.body[0].name_ru).toBe('Кара-Балта');
    const popular = await ctx.http().get(`${API}/localities`).expect(200);
    expect(popular.body[0]).toMatchObject({ name_ru: 'Бишкек', is_popular: true, location: { lat: 42.8746, lng: 74.5698 } });
    expect(popular.body.every((l: { is_popular: boolean }) => l.is_popular)).toBe(true);
  });

  it('nearest locality to GPS point', async () => {
    const res = await ctx.http().get(`${API}/localities/nearest`).query({ lat: 42.48, lng: 78.39 }).expect(200);
    expect(res.body.locality.name_ru).toBe('Каракол');
    await ctx.http().get(`${API}/localities/nearest`).query({ lat: 55.75, lng: 37.61 }).expect(400);
  });
});

describe('Wallet, shifts and payments', () => {
  let ctx: TestContext;
  beforeAll(async () => (ctx = await createTestApp()));
  afterAll(async () => {
    await assertLedgerConsistent(ctx);
    await ctx.close();
  });

  it('new wallet is empty; driver cannot work until top-up or shift', async () => {
    const u = await login(ctx);
    const w = await ctx.http().get(`${API}/me/wallet`).set(auth(u)).expect(200);
    expect(w.body).toMatchObject({ balance: 0, currency: 'KGS', shifts: [] });
    expect(w.body.modules.find((m: { module: string }) => m.module === 'intercity'))
      .toMatchObject({ can_work: false, blocked_reason: 'BALANCE_TOO_LOW', tariff: { shift_price: som(200), commission_percent: 5 } });
    const providers = await ctx.http().get(`${API}/billing/providers`).expect(200);
    expect(providers.body.providers).toEqual(['freedompay', 'test']);
  });

  it('test top-up credits immediately and shows in history', async () => {
    const u = await login(ctx);
    await topUp(ctx, u, som(1000));
    expect(await balance(ctx, u)).toBe(som(1000));
    const h = await ctx.http().get(`${API}/me/wallet/transactions`).set(auth(u)).expect(200);
    expect(h.body).toEqual([expect.objectContaining({ amount: som(1000), balance_after: som(1000), type: 'topup', reference_type: 'payment' })]);

    const low = await ctx.http().post(`${API}/me/wallet/topups`).set(auth(u)).send({ amount: som(10), provider: 'test' }).expect(422);
    expect(low.body).toMatchObject({ code: 'AMOUNT_OUT_OF_RANGE', message: 'Сумма должна быть от 50 до 50000 сом' });
    const unknown = await ctx.http().post(`${API}/me/wallet/topups`).set(auth(u)).send({ amount: som(100), provider: 'mbank' }).expect(422);
    expect(unknown.body.code).toBe('PAYMENT_PROVIDER_UNAVAILABLE');
  });

  it('shifts: paid from balance, idempotent, chained back to back', async () => {
    const u = await login(ctx);
    const poor = await ctx.http().post(`${API}/me/shifts`).set(auth(u)).set('Accept-Language', 'ky').send({ module: 'cargo' }).expect(402);
    expect(poor.body).toMatchObject({ code: 'INSUFFICIENT_BALANCE', message: 'Каражат жетишсиз: 300 сом керек, балансыңызда 0 сом' });

    await topUp(ctx, u, som(1000));
    const first = await ctx.http().post(`${API}/me/shifts`).set(auth(u)).send({ module: 'cargo', idempotency_key: 'tap-0001' }).expect(201);
    const again = await ctx.http().post(`${API}/me/shifts`).set(auth(u)).send({ module: 'cargo', idempotency_key: 'tap-0001' }).expect(201);
    expect(again.body.id).toBe(first.body.id);
    expect(await balance(ctx, u)).toBe(som(700));
    const hours = (Date.parse(first.body.ends_at) - Date.parse(first.body.starts_at)) / 3600_000;
    expect(hours).toBe(24);

    const second = await ctx.http().post(`${API}/me/shifts`).set(auth(u)).send({ module: 'cargo' }).expect(201);
    expect(second.body.starts_at).toBe(first.body.ends_at);

    const w = await ctx.http().get(`${API}/me/wallet`).set(auth(u)).expect(200);
    expect(w.body.shifts).toEqual([{ module: 'cargo', starts_at: first.body.starts_at, ends_at: second.body.ends_at }]);
    expect(w.body.modules.find((m: { module: string }) => m.module === 'cargo')).toMatchObject({ can_work: true, via: 'shift' });
  });

  it('Freedom Pay: init is signed, callback credits once, forged callbacks are rejected', async () => {
    const u = await login(ctx);
    const fetchSpy = jest.spyOn(global, 'fetch').mockResolvedValue(new Response(
      '<?xml version="1.0"?><response><pg_status>ok</pg_status><pg_payment_id>987654</pg_payment_id><pg_redirect_url>https://pay.test/987654</pg_redirect_url></response>',
    ));
    const created = await ctx.http().post(`${API}/me/wallet/topups`).set(auth(u)).send({ amount: som(500), provider: 'freedompay' }).expect(201);
    const [url, init] = fetchSpy.mock.calls[0] as [string, RequestInit];
    fetchSpy.mockRestore();
    expect(created.body).toMatchObject({ status: 'pending', payment_url: 'https://pay.test/987654', amount: som(500) });

    expect(url).toBe('https://api.freedompay.kg/init_payment.php');
    const sent = Object.fromEntries(new URLSearchParams(init.body as URLSearchParams));
    expect(sent).toMatchObject({ pg_merchant_id: '555001', pg_order_id: created.body.id, pg_amount: '500', pg_currency: 'KGS',
      pg_result_url: 'https://api.test/api/v1/payments/freedompay/result' });
    expect(verifyFreedomPay('init_payment.php', sent, FP_SECRET)).toBe(true);

    const callback = (p: Record<string, string>, secret = FP_SECRET) => {
      const params = { ...p, pg_salt: 'salt1' } as Record<string, string>;
      params.pg_sig = freedomPaySignature('result', params, secret);
      return ctx.http().post(`${API}/payments/freedompay/result`).type('form').send(params).expect(200);
    };
    const base = { pg_order_id: created.body.id, pg_payment_id: '987654', pg_amount: '500', pg_result: '1' };

    const forged = parseFreedomPayXml((await callback(base, 'wrong-secret')).text);
    expect(forged.pg_status).toBe('rejected');
    const tampered = parseFreedomPayXml((await callback({ ...base, pg_amount: '50000' })).text);
    expect(tampered).toMatchObject({ pg_status: 'rejected', pg_description: 'amount mismatch' });
    expect(await balance(ctx, u)).toBe(0);

    const ok = await callback(base);
    expect(ok.headers['content-type']).toMatch(/application\/xml/);
    const okXml = parseFreedomPayXml(ok.text);
    expect(okXml.pg_status).toBe('ok');
    expect(verifyFreedomPay('result', okXml, FP_SECRET)).toBe(true);
    await callback(base); // повтор колбэка
    expect(await balance(ctx, u)).toBe(som(500));

    const status = await ctx.http().get(`${API}/me/wallet/topups/${created.body.id}`).set(auth(u)).expect(200);
    expect(status.body).toMatchObject({ status: 'succeeded', paid_at: expect.any(String) });
    const { rows } = await ctx.pool.query('SELECT signature_ok FROM payment_events WHERE payment_id = $1 ORDER BY id', [created.body.id]);
    expect(rows.map((r) => r.signature_ok)).toEqual([false, true, true, true]);
  });

  it('admin finance: tariffs, manual adjustment, payments, summary; other roles forbidden', async () => {
    const finance = await adminToken(ctx, 'finance');
    const moderator = await adminToken(ctx, 'moderator');
    await ctx.http().get(`${API}/admin/tariffs`).set(auth({ access: moderator })).expect(403);

    const tariffs = await ctx.http().get(`${API}/admin/tariffs`).set(auth({ access: finance })).expect(200);
    const special = tariffs.body.find((t: { module: string }) => t.module === 'special');
    expect(special).toMatchObject({ shift_price: som(500), commission_fixed: som(200) });
    await ctx.http().patch(`${API}/admin/tariffs/${special.id}`).set(auth({ access: finance })).send({ commission_fixed: som(250) }).expect(204);
    const pub = await ctx.http().get(`${API}/billing/tariffs`).expect(200);
    expect(pub.body.find((t: { module: string }) => t.module === 'special').commission_fixed).toBe(som(250));
    await ctx.http().patch(`${API}/admin/tariffs/${special.id}`).set(auth({ access: finance })).send({ commission_fixed: som(200) }).expect(204);
    // тариф без смены и без комиссии не имеет смысла
    await ctx.http().patch(`${API}/admin/tariffs/${special.id}`).set(auth({ access: finance })).send({ shift_price: null, commission_fixed: 0 }).expect(400);

    const u = await login(ctx);
    const bonus = await ctx.http().post(`${API}/admin/users/${u.userId}/wallet/adjust`).set(auth({ access: finance }))
      .send({ amount: som(150), reason: 'Компенсация за сбой' }).expect(201);
    expect(bonus.body.balance).toBe(som(150));
    const over = await ctx.http().post(`${API}/admin/users/${u.userId}/wallet/adjust`).set(auth({ access: finance }))
      .send({ amount: -som(151), reason: 'Штраф' }).expect(402);
    expect(over.body.code).toBe('INSUFFICIENT_BALANCE');

    const payments = await ctx.http().get(`${API}/admin/payments`).query({ status: 'succeeded' }).set(auth({ access: finance })).expect(200);
    expect(payments.body.length).toBeGreaterThan(0);
    expect(payments.body.every((p: { status: string }) => p.status === 'succeeded')).toBe(true);
    const summary = await ctx.http().get(`${API}/admin/finance/summary`).set(auth({ access: finance })).expect(200);
    expect(summary.body.topups_today).toBeGreaterThan(0);
  });
});
