import { auth, createTestApp, login, loginDriver, randomPlate, TestContext } from './support/app';
import { API, approvedDriver, assertLedgerConsistent, balance, LOC, som, topUp } from './support/market';

/** Завтра по Бишкеку: дата для поиска и время отправления 08:00. */
const tomorrow = new Date(Date.now() + 86400_000).toLocaleDateString('sv-SE', { timeZone: 'Asia/Bishkek' });
const departure = `${tomorrow}T08:00:00+06:00`;

describe('Intercity', () => {
  let ctx: TestContext;
  let L: Record<string, number>;
  beforeAll(async () => {
    ctx = await createTestApp();
    L = {};
    for (const n of ['Бишкек', 'Балыкчы', 'Чолпон-Ата', 'Каракол', 'Нарын']) L[n] = await LOC(ctx, n);
  });
  afterAll(async () => {
    await assertLedgerConsistent(ctx);
    await ctx.close();
  });

  const route = () => [
    { locality_id: L['Бишкек'], price_from_origin: 0 },
    { locality_id: L['Балыкчы'], price_from_origin: som(400) },
    { locality_id: L['Чолпон-Ата'], price_from_origin: som(600) },
    { locality_id: L['Каракол'], price_from_origin: som(900) },
  ];

  async function publishedTrip(opts: { parcels?: boolean } = {}) {
    const d = await approvedDriver(ctx, 'sedan');
    await topUp(ctx, d, som(500));
    const res = await ctx.http().post(`${API}/me/intercity/trips`).set(auth(d)).send({
      vehicle_id: d.vehicleId, departure_at: departure, seats_total: 4, route: route(),
      accepts_parcels: !!opts.parcels, parcel_price: opts.parcels ? som(300) : undefined,
      pickup_address: 'Западный автовокзал', pickup_point: { lat: 42.8766, lng: 74.5555 },
    }).expect(201);
    return { d, trip: res.body };
  }

  it('publishing requires verified driver, suitable vehicle, valid route and work access', async () => {
    const fresh = await loginDriver(ctx);
    const car = await ctx.http().post(`${API}/me/vehicles`).set(auth(fresh))
      .send({ category_code: 'sedan', make: 'Kia', model: 'K5', plate_number: randomPlate(), specs: { seats: 4 } }).expect(201);
    const body = { vehicle_id: car.body.id, departure_at: departure, seats_total: 3, route: route() };
    const unverified = await ctx.http().post(`${API}/me/intercity/trips`).set(auth(fresh)).send(body).expect(403);
    expect(unverified.body.code).toBe('DRIVER_NOT_VERIFIED');

    const d = await approvedDriver(ctx, 'sedan');
    const ok = { ...body, vehicle_id: d.vehicleId };
    const broke = await ctx.http().post(`${API}/me/intercity/trips`).set(auth(d)).send(ok).expect(402);
    expect(broke.body).toMatchObject({ code: 'BALANCE_TOO_LOW', message: 'Пополните баланс до 100 сом или купите смену, чтобы брать заказы' });
    await topUp(ctx, d, som(100));

    const past = await ctx.http().post(`${API}/me/intercity/trips`).set(auth(d)).send({ ...ok, departure_at: '2020-01-01T08:00:00Z' }).expect(422);
    expect(past.body.code).toBe('DEPARTURE_IN_PAST');
    const badRoute = await ctx.http().post(`${API}/me/intercity/trips`).set(auth(d))
      .send({ ...ok, route: [route()[0], { ...route()[1], price_from_origin: 0 }] }).expect(422);
    expect(badRoute.body.code).toBe('ROUTE_INVALID');
    await ctx.http().post(`${API}/me/intercity/trips`).set(auth(d)).send({ ...ok, seats_total: 5 }).expect(400);

    const porter = await approvedDriver(ctx, 'porter');
    const unsuitable = await ctx.http().post(`${API}/me/intercity/trips`).set(auth(porter)).send({ ...ok, vehicle_id: porter.vehicleId }).expect(422);
    expect(unsuitable.body.code).toBe('VEHICLE_NOT_SUITABLE');

    const created = await ctx.http().post(`${API}/me/intercity/trips`).set(auth(d)).send(ok).expect(201);
    expect(created.body).toMatchObject({ status: 'scheduled', seats_available: 3, price_per_seat: som(900), from: { name_ru: 'Бишкек' }, to: { name_ru: 'Каракол' } });
  });

  it('search finds trips passing through both points in order, priced by segment', async () => {
    const { trip } = await publishedTrip();
    const find = async (q: Record<string, unknown>) =>
      (await ctx.http().get(`${API}/intercity/trips`).query(q).expect(200)).body.find((t: { id: string }) => t.id === trip.id);

    const seg = await find({ from: L['Балыкчы'], to: L['Каракол'], date: tomorrow });
    expect(seg).toMatchObject({ price: som(500), from: { name_ru: 'Балыкчы' }, to: { name_ru: 'Каракол', name_ky: 'Каракол' }, seats_available: 4 });
    expect(seg.driver).toMatchObject({ name: 'Водитель Тест', phone: null });
    expect(seg.vehicle.plate_number).toBeNull();
    expect(seg.route.map((p: { locality: { name_ru: string } }) => p.locality.name_ru)).toEqual(['Бишкек', 'Балыкчы', 'Чолпон-Ата', 'Каракол']);

    expect(await find({ from: L['Каракол'], to: L['Бишкек'], date: tomorrow })).toBeUndefined();
    expect(await find({ from: L['Бишкек'], to: L['Нарын'] })).toBeUndefined();
    expect(await find({ from: L['Бишкек'], to: L['Каракол'], seats: 5 })).toBeUndefined();
    expect(await find({ from: L['Бишкек'], to: L['Каракол'], parcels: true })).toBeUndefined();
    expect(await find({ from: L['Бишкек'], to: L['Чолпон-Ата'] })).toMatchObject({ price: som(600) });
  });

  it('booking → confirm charges commission and opens contacts; passenger cancel refunds it', async () => {
    const { d, trip } = await publishedTrip();
    const p = await login(ctx);
    const seatBody = { kind: 'seat', from_locality_id: L['Балыкчы'], to_locality_id: L['Каракол'], seats: 2 };

    const own = await ctx.http().post(`${API}/intercity/trips/${trip.id}/bookings`).set(auth(d)).send(seatBody).expect(422);
    expect(own.body.code).toBe('CANNOT_DEAL_WITH_SELF');
    const off = await ctx.http().post(`${API}/intercity/trips/${trip.id}/bookings`).set(auth(p)).send({ ...seatBody, to_locality_id: L['Нарын'] }).expect(422);
    expect(off.body.code).toBe('SEGMENT_NOT_ON_ROUTE');
    const parcel = await ctx.http().post(`${API}/intercity/trips/${trip.id}/bookings`).set(auth(p))
      .send({ kind: 'parcel', from_locality_id: L['Бишкек'], to_locality_id: L['Каракол'], parcel_description: 'Документы', recipient_phone: '+996555000111' }).expect(422);
    expect(parcel.body.code).toBe('PARCELS_NOT_ACCEPTED');

    const booking = await ctx.http().post(`${API}/intercity/trips/${trip.id}/bookings`).set(auth(p)).send(seatBody).expect(201);
    expect(booking.body).toMatchObject({ status: 'pending', price_total: som(1000), seats: 2, from: { name_ru: 'Балыкчы' } });
    const dup = await ctx.http().post(`${API}/intercity/trips/${trip.id}/bookings`).set(auth(p)).send(seatBody).expect(409);
    expect(dup.body.code).toBe('BOOKING_ALREADY_EXISTS');

    const driverView = await ctx.http().get(`${API}/me/intercity/trips/${trip.id}`).set(auth(d)).expect(200);
    expect(driverView.body.bookings[0]).toMatchObject({ id: booking.body.id, passenger: { id: p.userId, phone: null } });
    const notif = await ctx.http().get(`${API}/me/notifications`).set(auth(d)).expect(200);
    expect(notif.body).toMatchObject({ unread: 1, items: [{ type: 'intercity.booking_requested', payload: { booking_id: booking.body.id } }] });

    // чужой водитель не может подтвердить
    const stranger = await approvedDriver(ctx);
    await ctx.http().post(`${API}/me/intercity/bookings/${booking.body.id}/confirm`).set(auth(stranger)).expect(404);

    await ctx.http().post(`${API}/me/intercity/bookings/${booking.body.id}/confirm`).set(auth(d)).expect(204);
    expect(await balance(ctx, d)).toBe(som(500) - som(50)); // 5% от 1000 сом
    await ctx.http().post(`${API}/me/intercity/bookings/${booking.body.id}/confirm`).set(auth(d)).expect(409);

    const mine = await ctx.http().get(`${API}/me/intercity/bookings`).set(auth(p)).expect(200);
    expect(mine.body[0]).toMatchObject({ status: 'confirmed', trip: { seats_available: 2, driver: { phone: d.phone } } });
    expect(mine.body[0].trip.vehicle.plate_number).toEqual(expect.any(String));
    const afterConfirm = await ctx.http().get(`${API}/me/intercity/trips/${trip.id}`).set(auth(d)).expect(200);
    expect(afterConfirm.body.bookings[0].passenger.phone).toBe(p.phone);

    // мест не хватает для второго пассажира
    const p2 = await login(ctx);
    const big = await ctx.http().post(`${API}/intercity/trips/${trip.id}/bookings`).set(auth(p2)).send({ ...seatBody, seats: 3 }).expect(409);
    expect(big.body).toMatchObject({ code: 'NOT_ENOUGH_SEATS', message: 'Недостаточно свободных мест: осталось 2' });

    await ctx.http().post(`${API}/me/intercity/bookings/${booking.body.id}/cancel`).set(auth(p)).expect(204);
    expect(await balance(ctx, d)).toBe(som(500));
    expect((await ctx.http().get(`${API}/intercity/trips/${trip.id}`).expect(200)).body.seats_available).toBe(4);
  });

  it('parcels, trip lifecycle and two-way reviews', async () => {
    const { d, trip } = await publishedTrip({ parcels: true });
    const p = await login(ctx);
    const sender = await login(ctx);
    const seat = await ctx.http().post(`${API}/intercity/trips/${trip.id}/bookings`).set(auth(p))
      .send({ kind: 'seat', from_locality_id: L['Бишкек'], to_locality_id: L['Чолпон-Ата'], seats: 1 }).expect(201);
    const parcel = await ctx.http().post(`${API}/intercity/trips/${trip.id}/bookings`).set(auth(sender))
      .send({ kind: 'parcel', from_locality_id: L['Бишкек'], to_locality_id: L['Каракол'], parcel_description: 'Коробка 5 кг', recipient_name: 'Айбек', recipient_phone: '+996555000111' })
      .expect(201);
    expect(parcel.body).toMatchObject({ kind: 'parcel', seats: 0, price_total: som(300) });

    await ctx.http().post(`${API}/me/intercity/bookings/${seat.body.id}/confirm`).set(auth(d)).expect(204);
    const early = await ctx.http().post(`${API}/reviews`).set(auth(p)).send({ module: 'intercity', entity_id: seat.body.id, rating: 5 }).expect(422);
    expect(early.body.code).toBe('REVIEW_NOT_ALLOWED');

    await ctx.http().post(`${API}/me/intercity/trips/${trip.id}/complete`).set(auth(d)).expect(409);
    await ctx.http().post(`${API}/me/intercity/trips/${trip.id}/start`).set(auth(d)).expect(204);
    await ctx.http().post(`${API}/me/intercity/trips/${trip.id}/complete`).set(auth(d)).expect(204);

    const view = await ctx.http().get(`${API}/me/intercity/trips/${trip.id}`).set(auth(d)).expect(200);
    expect(view.body.status).toBe('completed');
    expect(Object.fromEntries(view.body.bookings.map((b: { kind: string; status: string }) => [b.kind, b.status])))
      .toEqual({ seat: 'completed', parcel: 'rejected' }); // неподтверждённая посылка закрылась при отправлении

    await ctx.http().post(`${API}/reviews`).set(auth(p)).send({ module: 'intercity', entity_id: seat.body.id, rating: 5, comment: 'Отличная поездка' }).expect(201);
    const twice = await ctx.http().post(`${API}/reviews`).set(auth(p)).send({ module: 'intercity', entity_id: seat.body.id, rating: 1 }).expect(409);
    expect(twice.body.code).toBe('REVIEW_ALREADY_EXISTS');
    await ctx.http().post(`${API}/reviews`).set(auth(d)).send({ module: 'intercity', entity_id: seat.body.id, rating: 4 }).expect(201);
    await ctx.http().post(`${API}/reviews`).set(auth(sender)).send({ module: 'intercity', entity_id: seat.body.id, rating: 1 }).expect(404);

    const card = (await ctx.http().get(`${API}/intercity/trips/${trip.id}`).expect(200)).body.driver;
    expect(card).toMatchObject({ rating: 5, rating_count: 1, completed_count: 1 });
    const reviews = await ctx.http().get(`${API}/users/${d.userId}/reviews`).expect(200);
    expect(reviews.body).toEqual([expect.objectContaining({ rating: 5, comment: 'Отличная поездка', module: 'intercity' })]);
    const me = await ctx.http().get(`${API}/me`).set(auth(p)).expect(200);
    expect(me.body).toMatchObject({ client_rating: { value: 4, count: 1 } });
  });

  it('driver with an active shift pays no commission; cancelling a trip cancels bookings', async () => {
    const { d, trip } = await publishedTrip();
    await ctx.http().post(`${API}/me/shifts`).set(auth(d)).send({ module: 'intercity' }).expect(201);
    const before = await balance(ctx, d);
    const p = await login(ctx);
    const b = await ctx.http().post(`${API}/intercity/trips/${trip.id}/bookings`).set(auth(p))
      .send({ kind: 'seat', from_locality_id: L['Бишкек'], to_locality_id: L['Каракол'], seats: 3 }).expect(201);
    await ctx.http().post(`${API}/me/intercity/bookings/${b.body.id}/confirm`).set(auth(d)).expect(204);
    expect(await balance(ctx, d)).toBe(before);

    await ctx.http().post(`${API}/me/intercity/trips/${trip.id}/cancel`).set(auth(d)).expect(204);
    const mine = await ctx.http().get(`${API}/me/intercity/bookings`).set(auth(p)).expect(200);
    expect(mine.body[0].status).toBe('cancelled_by_driver');
    const n = await ctx.http().get(`${API}/me/notifications`).set(auth(p)).expect(200);
    expect(n.body.items.map((x: { type: string }) => x.type)).toEqual(['intercity.trip_cancelled', 'intercity.booking_confirmed']);
    await ctx.http().post(`${API}/me/notifications/read`).set(auth(p)).send({}).expect(204);
    expect((await ctx.http().get(`${API}/me/notifications`).set(auth(p)).expect(200)).body.unread).toBe(0);
  });
});
